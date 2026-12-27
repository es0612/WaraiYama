import AVFoundation
import Combine
import Observation

/// 動画を1回見る間の、再生と笑いの記録。
@MainActor
@Observable
final class WatchModel {
    enum Phase: Equatable {
        case loading, ready, playing, paused, finished, failed
    }

    let url: URL
    let player: AVPlayer
    private(set) var phase = Phase.loading
    private(set) var log = LaughLog()
    /// 動画の長さ（秒）。
    private(set) var duration = 0.0
    @ObservationIgnored private var observations: Set<AnyCancellable> = []

    init(url: URL) {
        self.url = url
        player = AVPlayer(url: url)
        player.actionAtItemEnd = .pause
        observePlayback()
    }

    /// 動画の中の今の時刻（秒）。
    var time: Double { player.currentTime().seconds }

    func load() async {
        guard phase == .loading, let asset = player.currentItem?.asset else { return }
        do {
            let (length, isPlayable) = try await asset.load(.duration, .isPlayable)
            guard isPlayable, length.isNumeric, length.seconds > 0 else {
                phase = .failed
                return
            }
            duration = length.seconds
            phase = .ready
        } catch {
            if !Task.isCancelled { phase = .failed }
        }
    }

    func play() {
        // 消音スイッチが入っていても、動画の音を出す。
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        phase = .playing
        player.play()
    }

    func pause() {
        guard phase == .playing else { return }
        phase = .paused
        player.pause()
    }

    /// 記録を消して、はじめから見る。
    func restart() async {
        log = LaughLog()
        await player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        play()
    }

    /// だれかが笑った。見ている間だけ残す。
    func laugh(_ memberID: FamilyMember.ID) {
        guard phase == .playing else { return }
        log.record(memberID, at: time)
    }

    /// 再生が止まったことに気づき、最後まで見たのか途中なのかを分ける。
    private func observePlayback() {
        NotificationCenter.default
            .publisher(for: .AVPlayerItemDidPlayToEndTime, object: player.currentItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.finish() }
            }
            .store(in: &observations)
        player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.checkStopped() }
            }
            .store(in: &observations)
    }

    private func finish() {
        guard phase == .playing || phase == .paused else { return }
        phase = .finished
    }

    private func checkStopped() {
        guard phase == .playing, player.timeControlStatus == .paused else { return }
        if player.currentItem?.status == .failed {
            phase = .failed
        } else if duration - time >= 0.3 {
            // 電話やイヤホンの抜けなど、こちらが止めたのではないとき。
            phase = .paused
        }
    }

    func stop() {
        player.pause()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
