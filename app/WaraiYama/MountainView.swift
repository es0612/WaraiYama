import SwiftUI

/// 笑いの山を見て、水の高さで残す場面を決める画面。
struct MountainView<Actions: View>: View {
    let mountain: LaughMountain
    /// 場面の絵。無ければ文字だけを出す。
    let stills: SceneStills?
    /// 残す場面が決まったとき。場面と、そのときの水の高さを渡す。
    let onMake: ([LaughMountain.Scene], Double) -> Void
    /// 見直すなど、この画面から離れるためのボタン。
    let actions: Actions
    @State private var waterLevel: Double

    init(
        mountain: LaughMountain,
        waterLevel: Double = 0.4,
        stills: SceneStills? = nil,
        onMake: @escaping ([LaughMountain.Scene], Double) -> Void = { _, _ in },
        @ViewBuilder actions: () -> Actions
    ) {
        self.mountain = mountain
        self.stills = stills
        self.onMake = onMake
        self.actions = actions()
        _waterLevel = State(initialValue: waterLevel)
    }

    var body: some View {
        let scenes = mountain.scenes(above: waterLevel)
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
                        HStack(spacing: 12) { actions }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        title
                        actions
                    }
                }
                .buttonStyle(SoftButtonStyle())
                if mountain.laughs.isEmpty {
                    NoLaughs()
                } else {
                    chart(scenes)
                    WaterSlider(level: $waterLevel, scenes: scenes)
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            length(scenes)
                            Spacer(minLength: 12)
                            makeButton(scenes)
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            length(scenes)
                            makeButton(scenes)
                        }
                    }
                    SceneList(mountain: mountain, scenes: scenes, stills: stills)
                }
            }
            .padding(24)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Color.ink)
        .background(Color.ground, ignoresSafeAreaEdges: .all)
    }

    private var title: some View {
        Text("わらいの山")
            .font(.system(.largeTitle, design: .rounded).bold())
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private func length(_ scenes: [LaughMountain.Scene]) -> some View {
        LengthSummary(duration: mountain.duration, scenes: scenes)
            .fixedSize()
    }

    private func makeButton(_ scenes: [LaughMountain.Scene]) -> some View {
        Button("この山でつくる") { onMake(scenes, waterLevel) }
            .buttonStyle(MainButtonStyle())
            .fixedSize()
    }

    private func chart(_ scenes: [LaughMountain.Scene]) -> some View {
        VStack(spacing: 6) {
            MountainChart(mountain: mountain, scenes: scenes, waterLevel: waterLevel)
                .frame(height: 300)
            HStack {
                Text(0.0.clockText)
                Spacer()
                Text((mountain.duration / 2).clockText)
                Spacer()
                Text(mountain.duration.clockText)
            }
            .font(.system(.subheadline, design: .rounded).monospacedDigit())
            .accessibilityHidden(true)
        }
    }
}

extension MountainView where Actions == EmptyView {
    init(mountain: LaughMountain, waterLevel: Double = 0.4) {
        self.init(mountain: mountain, waterLevel: waterLevel) { EmptyView() }
    }
}

/// だれもたたかなかったとき。
private struct NoLaughs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("まだ、山がない")
                .font(.system(.title2, design: .rounded).bold())
            Text("動画を見ながら、笑ったところでたたくと、ここに山ができる。")
                .font(.system(.body, design: .rounded))
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

/// 水の高さを変えるつまみ。
private struct WaterSlider: View {
    @Binding var level: Double
    let scenes: [LaughMountain.Scene]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("水を上げると、低い山が沈んで短くなる")
                .font(.system(.headline, design: .rounded))
                .accessibilityHidden(true)
            // いちばん高い山は、いつも水の上に残す。
            Slider(value: $level, in: 0.05...0.95) {
                Text("水の高さ")
            }
            .tint(.water)
            .accessibilityValue("\(Int((level * 100).rounded()))パーセント、\(scenes.count)場面で\(scenes.totalLength.clockText)")
        }
    }
}

/// 元の長さと、残す長さ。
private struct LengthSummary: View {
    let duration: Double
    let scenes: [LaughMountain.Scene]

    var body: some View {
        Text("\(duration.clockText) → \(scenes.totalLength.clockText)")
            .font(.system(.title, design: .rounded).bold().monospacedDigit())
            .accessibilityLabel("\(duration.clockText)の動画が、\(scenes.totalLength.clockText)になる")
    }
}

#if DEBUG
#Preview("サンプル") {
    MountainView(mountain: .sample)
}

#Preview("だれも笑わなかった") {
    MountainView(mountain: LaughMountain(duration: 240, members: [], laughs: []))
}
#endif
