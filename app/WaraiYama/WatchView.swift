import SwiftUI

/// 家族で動画を見ながら、笑ったら自分の角をたたく画面。
struct WatchView: View {
    let model: WatchModel
    let members: [FamilyMember]
    let onFinish: (LaughMountain) -> Void
    let onQuit: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color.black
            PlayerSurface(player: model.player)
                .accessibilityLabel("動画")
            CornerPads(members: members) { model.laugh($0) }
            controls
        }
        .ignoresSafeArea()
        .persistentSystemOverlays(.hidden)
        // 端をたたいたときに、iPad の操作が先に動かないようにする。
        .defersSystemGestures(on: .all)
        .statusBarHidden()
        .task { await model.load() }
        .onChange(of: model.phase) { _, phase in
            if phase == .finished {
                onFinish(model.log.mountain(duration: model.duration, members: members))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model.pause() }
        }
        .onDisappear { model.stop() }
    }

    @ViewBuilder
    private var controls: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .controlSize(.large)
                .tint(.white)
        case .ready:
            WatchPanel(title: "わらったら、たたく！", note: "自分の角を、はじめる前にためしてみよう。") {
                Button("さいせい") { model.play() }
                    .buttonStyle(MainButtonStyle())
                Button("やめる", action: onQuit)
                    .buttonStyle(SoftButtonStyle())
            }
        case .playing:
            PlayingBar(model: model)
        case .paused:
            WatchPanel(title: "ひとやすみ", note: nil) {
                Button("つづける") { model.play() }
                    .buttonStyle(MainButtonStyle())
                Button("はじめから") { Task { await model.restart() } }
                    .buttonStyle(SoftButtonStyle())
                Button("やめる", action: onQuit)
                    .buttonStyle(SoftButtonStyle())
            }
        case .failed:
            WatchPanel(title: "この動画は再生できなかった", note: "別の動画をためしてください。") {
                Button("動画をえらびなおす", action: onQuit)
                    .buttonStyle(MainButtonStyle())
            }
        case .finished:
            EmptyView()
        }
    }
}

/// 動画の上に出す、まんなかの案内。
private struct WatchPanel<Buttons: View>: View {
    let title: String
    let note: String?
    @ViewBuilder let buttons: Buttons

    var body: some View {
        VStack(spacing: 18) {
            Text(title)
                .font(.system(.title, design: .rounded).bold())
                .accessibilityAddTraits(.isHeader)
            if let note {
                Text(note)
                    .font(.system(.body, design: .rounded))
            }
            buttons
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Color.ink)
        .padding(28)
        .background(Color.ground, in: .rect(cornerRadius: 24))
        .frame(maxWidth: 380)
        .padding(16)
    }
}

/// 見ている間の、進み具合と一時停止。
private struct PlayingBar: View {
    let model: WatchModel

    var body: some View {
        VStack(spacing: 10) {
            Button {
                model.pause()
            } label: {
                Image(systemName: "pause.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.black.opacity(0.45), in: .circle)
                    // 動画の外の黒い所に重なっても、丸が見えるようにする。
                    .overlay { Circle().stroke(.white.opacity(0.6), lineWidth: 2) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("一時停止")
            TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                let played = model.duration > 0 ? min(max(model.time / model.duration, 0), 1) : 0
                Capsule()
                    .fill(.white.opacity(0.35))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(Color.mountain)
                                .frame(width: proxy.size.width * played)
                        }
                    }
                    .frame(width: 220, height: 8)
                    .accessibilityElement()
                    .accessibilityLabel("進み具合")
                    .accessibilityValue("\(model.duration.clockText)のうち\((model.duration * played).clockText)")
            }
        }
        .padding(.bottom, 28)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
}
