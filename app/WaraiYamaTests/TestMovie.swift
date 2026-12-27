import AVFoundation
import Testing

/// テストの中で作る小さな動画。1秒ごとに明るくなるので、どこを切り出したかが分かる。
enum TestMovie {
    static let size = CGSize(width: 320, height: 180)

    static func brightness(atSecond second: Int) -> Int { 30 + second * 30 }

    static func make(seconds: Int, transform: CGAffineTransform = .identity, hasSound: Bool = false) async throws -> URL {
        let picture = try await makePicture(seconds: seconds, transform: transform)
        guard hasSound else { return picture }
        let sound = try makeSound(seconds: seconds)
        let composition = AVMutableComposition()
        for (url, type) in [(picture, AVMediaType.video), (sound, .audio)] {
            let asset = AVURLAsset(url: url)
            defer { withExtendedLifetime(asset) {} }
            let source = try #require(try await asset.loadTracks(withMediaType: type).first)
            let track = try #require(composition.addMutableTrack(withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid))
            let range = try await source.load(.timeRange)
            try track.insertTimeRange(range, of: source, at: .zero)
            if type == .video { track.preferredTransform = transform }
        }
        let session = try #require(AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough))
        let url = newFile("mov")
        session.outputURL = url
        session.outputFileType = .mov
        await session.export()
        try #require(session.status == .completed, "\(String(describing: session.error))")
        return url
    }

    /// 動画のその時刻の、まんなかの明るさ（0〜255）。
    static func brightness(of url: URL, at seconds: Double) async throws -> Int {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let image = try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image
        var pixel: [UInt8] = [0, 0, 0, 0]
        let context = try #require(CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(pixel[0])
    }

    private static func newFile(_ type: String) -> URL {
        FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).\(type)")
    }

    private static func makePicture(seconds: Int, transform: CGAffineTransform) async throws -> URL {
        let (width, height) = (Int(size.width), Int(size.height))
        let url = newFile("mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
        ])
        input.transform = transform
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        try #require(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<(seconds * 10) {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, nil, &buffer)
            let pixels = try #require(buffer)
            CVPixelBufferLockBaseAddress(pixels, [])
            memset(CVPixelBufferGetBaseAddress(pixels), Int32(brightness(atSecond: frame / 10)), CVPixelBufferGetDataSize(pixels))
            CVPixelBufferUnlockBaseAddress(pixels, [])
            adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(seconds), timescale: 1))
        await writer.finishWriting()
        return url
    }

    private static func makeSound(seconds: Int) throws -> URL {
        let url = newFile("m4a")
        let file = try AVAudioFile(forWriting: url, settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1,
        ])
        let count = AVAudioFrameCount(44_100 * seconds)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count))
        buffer.frameLength = count
        let samples = try #require(buffer.floatChannelData?[0])
        for index in 0..<Int(count) { samples[index] = sin(Float(index) * 0.06) * 0.3 }
        try file.write(from: buffer)
        return url
    }
}
