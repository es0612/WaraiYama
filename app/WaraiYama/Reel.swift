import AVFoundation
import Photos

/// 短い動画を作れなかった、または残せなかった理由。
enum ReelFailure: Error, Equatable {
    case unreadable
    case notAllowed
    case noSpace
    case unknown

    init(_ error: any Error) {
        if let failure = error as? ReelFailure {
            self = failure
        } else if (error as? AVError)?.code == .diskFull
            || (error as? PHPhotosError)?.code == .notEnoughSpace
            || (error as? CocoaError)?.code == .fileWriteOutOfSpace {
            self = .noSpace
        } else {
            self = .unknown
        }
    }

    var message: String {
        switch self {
        case .unreadable: "この動画からは、短い動画を作れなかった。"
        case .notAllowed: "写真アプリへの保存が許可されていない。設定で「写真」への追加を許可してください。"
        case .noSpace: "iPad の空きが足りない。いらないものを消してから、もう一度ためしてください。"
        case .unknown: "保存できなかった。このアプリを開いたまま、もう一度ためしてください。"
        }
    }
}

/// 残す場面をつないで、1本の動画にする。元の動画は読むだけで、書き換えない。
enum Reel {
    static func compose(_ scenes: [LaughMountain.Scene], from url: URL) async throws -> AVComposition {
        let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        // トラックは元の動画を弱くしか持たない。つなぎ終わる前に元が消えると失敗するので、最後まで残す。
        defer { withExtendedLifetime(asset) {} }
        guard let video = try await asset.loadTracks(withMediaType: .video).first else { throw ReelFailure.unreadable }
        let (videoRange, transform) = try await video.load(.timeRange, .preferredTransform)
        // iPhone の動画には立体音響など音が2つ入っていることがある。ふだん鳴るほうだけを使う。
        let sounds = try await asset.loadTracks(withMediaType: .audio)
        var audio = sounds.first
        for sound in sounds where try await sound.load(.isEnabled) {
            audio = sound
            break
        }
        let audioRange = try await audio?.load(.timeRange)

        let composition = AVMutableComposition()
        guard let videoTrack = composition.addMutableTrack(
            withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid
        ) else { throw ReelFailure.unreadable }
        // 縦向きで撮った動画の向きは、この変換に入っている。
        videoTrack.preferredTransform = transform
        let audioTrack = audio == nil ? nil : composition.addMutableTrack(
            withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid
        )

        var end = CMTime.zero
        for scene in scenes {
            let range = CMTimeRange(start: time(scene.start), end: time(scene.end)).intersection(videoRange)
            guard !range.isEmpty else { continue }
            try videoTrack.insertTimeRange(range, of: video, at: end)
            if let audio, let audioTrack, let audioRange {
                // 音が絵より短い動画でも、ずれないように重なる所だけを入れる。
                let heard = range.intersection(audioRange)
                if !heard.isEmpty {
                    try audioTrack.insertTimeRange(heard, of: audio, at: end + (heard.start - range.start))
                }
            }
            end = end + range.duration
        }
        guard end > .zero else { throw ReelFailure.unreadable }
        return composition
    }

    /// つないだ動画をファイルに書き出す。
    static func export(
        _ composition: AVComposition,
        to file: URL,
        progress: @escaping @MainActor (Double) -> Void
    ) async throws {
        // 明るさの幅が広い動画（HDR）を保てる形を先にためす。
        var preset = AVAssetExportPresetHEVCHighestQuality
        if await !AVAssetExportSession.compatibility(ofExportPreset: preset, with: composition, outputFileType: .mov) {
            preset = AVAssetExportPresetHighestQuality
        }
        guard let session = AVAssetExportSession(asset: composition, presetName: preset) else {
            throw ReelFailure.unreadable
        }
        // 取り消しは、別の場所から呼んでよいと決まっている。
        nonisolated(unsafe) let exporting = session
        session.outputURL = file
        session.outputFileType = .mov
        let reporting = Task { @MainActor in
            while !Task.isCancelled {
                progress(Double(session.progress))
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
        defer { reporting.cancel() }
        await withTaskCancellationHandler {
            await session.export()
        } onCancel: {
            exporting.cancelExport()
        }
        try Task.checkCancellation()
        guard session.status == .completed else { throw session.error ?? ReelFailure.unknown }
    }

    /// 写真アプリに足してよいかをたずねる。
    static func askToAddToPhotos() async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw ReelFailure.notAllowed }
    }

    /// 写真アプリに新しい動画として足す。
    static func addToPhotos(_ file: URL) async throws {
        try await PHPhotoLibrary.shared().performChanges {
            _ = PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL: file)
        }
    }

    private static func time(_ seconds: Double) -> CMTime {
        CMTime(seconds: seconds, preferredTimescale: 600)
    }
}
