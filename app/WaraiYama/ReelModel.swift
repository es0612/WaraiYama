import AVFoundation
import Observation

/// できあがった短い動画の、再生と保存。
@MainActor
@Observable
final class ReelModel {
    enum Phase: Equatable {
        case preparing, ready, failed(ReelFailure)
    }

    enum Saving: Equatable {
        case notYet, inProgress(Double), done, failed(ReelFailure)
    }

    let scenes: [LaughMountain.Scene]
    let player = AVPlayer()
    private(set) var phase = Phase.preparing
    private(set) var saving = Saving.notYet

    private let url: URL
    private var composition: AVComposition?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(url: URL, scenes: [LaughMountain.Scene]) {
        self.url = url
        self.scenes = scenes
    }

    func prepare() async {
        guard phase == .preparing else { return }
        do {
            let composition = try await Reel.compose(scenes, from: url)
            self.composition = composition
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            player.replaceCurrentItem(with: AVPlayerItem(asset: composition))
            phase = .ready
        } catch {
            if !Task.isCancelled { phase = .failed(.unreadable) }
        }
    }

    func save() {
        guard let composition else { return }
        switch saving {
        case .inProgress, .done: return
        case .notYet, .failed: break
        }
        player.pause()
        saving = .inProgress(0)
        task = Task { await write(composition) }
    }

    private func write(_ composition: AVComposition) async {
        var file: URL?
        defer { file.map { try? FileManager.default.removeItem(at: $0) } }
        do {
            // 書き出しを待ったあとで断られないように、先にたずねる。
            try await Reel.askToAddToPhotos()
            let target = try MovieShelf.newFile()
            file = target
            try await Reel.export(composition, to: target) { [weak self] progress in
                guard let self, case .inProgress = saving else { return }
                saving = .inProgress(progress)
            }
            try await Reel.addToPhotos(target)
            saving = .done
        } catch {
            saving = Task.isCancelled ? .notYet : .failed(ReelFailure(error))
        }
    }

    func stop() {
        task?.cancel()
        player.pause()
    }
}
