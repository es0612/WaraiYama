import AVKit
import SwiftUI

/// できあがった短い動画を見て、写真アプリに保存する画面。
struct ReelView<Actions: View>: View {
    let model: ReelModel
    let mountain: LaughMountain
    let stills: SceneStills?
    @ViewBuilder let actions: Actions

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        title
                        Spacer(minLength: 12)
                        actions
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        title
                        actions
                    }
                }
                .buttonStyle(SoftButtonStyle())
                movie
                if model.phase == .ready {
                    SavePanel(saving: model.saving, onSave: model.save)
                }
                SceneList(mountain: mountain, scenes: model.scenes, stills: stills)
            }
            .padding(24)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Color.ink)
        .background(Color.ground, ignoresSafeAreaEdges: .all)
        .task { await model.prepare() }
        .onChange(of: isSaving) { _, isSaving in
            // 画面が消えると書き出しが止まるので、保存している間は消さない。
            UIApplication.shared.isIdleTimerDisabled = isSaving
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            model.stop()
        }
    }

    private var isSaving: Bool {
        if case .inProgress = model.saving { true } else { false }
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text("できあがり")
                .font(.system(.largeTitle, design: .rounded).bold())
                .accessibilityAddTraits(.isHeader)
            Text(model.scenes.totalLength.clockText)
                .font(.system(.title2, design: .rounded).bold().monospacedDigit())
        }
        .fixedSize()
    }

    @ViewBuilder
    private var movie: some View {
        Group {
            switch model.phase {
            case .preparing:
                ProgressView("つないでいる")
                    .tint(.white)
                    .foregroundStyle(.white)
            case .ready:
                VideoPlayer(player: model.player)
            case .failed(let failure):
                Text(failure.message)
                    .foregroundStyle(.white)
                    .padding(24)
            }
        }
        .font(.system(.body, design: .rounded))
        .frame(maxWidth: .infinity)
        .frame(height: 420)
        .background(.black)
        .clipShape(.rect(cornerRadius: 18))
    }
}

/// 保存のボタンと、進み具合や失敗の理由。
private struct SavePanel: View {
    let saving: ReelModel.Saving
    let onSave: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch saving {
            case .notYet:
                saveButton("写真アプリに保存")
                Text("元の動画はそのまま残ります。")
            case .inProgress(let progress):
                ProgressView(value: min(max(progress, 0), 1)) {
                    Text("保存している。このまま待ってください。")
                }
                .tint(.mountain)
                .frame(maxWidth: 420)
            case .done:
                Label("写真アプリに保存した", systemImage: "checkmark.circle.fill")
                    .font(.system(.title3, design: .rounded).bold())
            case .failed(let failure):
                Text(failure.message)
                if failure == .notAllowed, let settings = URL(string: UIApplication.openSettingsURLString) {
                    Button("設定をひらく") { openURL(settings) }
                        .buttonStyle(SoftButtonStyle())
                }
                saveButton("もう一度保存")
            }
        }
        .font(.system(.body, design: .rounded))
    }

    private func saveButton(_ title: String) -> some View {
        Button(title, action: onSave)
            .buttonStyle(MainButtonStyle())
    }
}
