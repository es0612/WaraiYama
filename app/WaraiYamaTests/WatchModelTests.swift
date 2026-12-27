import AVFoundation
import Testing
@testable import WaraiYama

/// 小さな動画をその場で作り、再生と記録がつながっているかを確かめる。
@MainActor
@Suite(.serialized)
struct WatchModelTests {
    @Test func 見ている間の笑いだけを残し最後まで見たら終わる() async throws {
        let model = WatchModel(url: try await movie(seconds: 3))
        await model.load()
        #expect(model.phase == .ready)
        #expect(abs(model.duration - 3) < 0.2)

        model.laugh(0)
        #expect(model.log.laughs.isEmpty)

        model.play()
        try await wait { model.time > 0.5 }
        (0..<4).forEach(model.laugh)
        #expect(model.log.laughs.map(\.memberID) == [0, 1, 2, 3])

        model.pause()
        model.laugh(1)
        #expect(model.phase == .paused)
        #expect(model.log.laughs.count == 4)

        model.play()
        try await wait { model.phase == .finished }
        model.stop()
    }

    @Test func はじめから見ると記録が消える() async throws {
        let model = WatchModel(url: try await movie(seconds: 3))
        await model.load()
        model.play()
        try await wait { model.time > 1 }
        model.laugh(0)
        await model.restart()
        #expect(model.log.laughs.isEmpty)
        #expect(model.phase == .playing)
        #expect(model.time < 1)
        model.stop()
    }

    @Test func こわれた動画は再生できないと分かる() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        try Data("これは動画ではない".utf8).write(to: url)
        let model = WatchModel(url: url)
        await model.load()
        #expect(model.phase == .failed)
    }

    private func wait(_ isDone: () -> Bool) async throws {
        for _ in 0..<300 where !isDone() { try await Task.sleep(for: .milliseconds(100)) }
        try #require(isDone())
    }

    private func movie(seconds: Int) async throws -> URL {
        let (width, height) = (320, 180)
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        try #require(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<(seconds * 10) {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, nil, &buffer)
            adaptor.append(try #require(buffer), withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(seconds), timescale: 1))
        await writer.finishWriting()
        return url
    }
}
