import SwiftUI

struct ContentView: View {
    /// 見終わった動画と、その笑いの山。
    private struct Viewing {
        let url: URL
        let mountain: LaughMountain
        let stills: SceneStills
        var waterLevel = 0.4
    }

    private enum Stage {
        case choose
        case watch(WatchModel)
        case mountain(Viewing)
        case reel(Viewing, ReelModel)
    }

    @AppStorage("family") private var family = Family()
    @State private var stage = Stage.choose

    var body: some View {
        switch stage {
        case .choose:
            ChooseView(family: $family) { stage = .watch(WatchModel(url: $0)) }
        case .watch(let model):
            WatchView(model: model, members: family.members) { mountain in
                stage = .mountain(Viewing(url: model.url, mountain: mountain, stills: SceneStills(url: model.url)))
            } onQuit: {
                chooseAgain()
            }
        case .mountain(let viewing):
            MountainView(mountain: viewing.mountain, waterLevel: viewing.waterLevel, stills: viewing.stills) { scenes, level in
                var viewing = viewing
                viewing.waterLevel = level
                stage = .reel(viewing, ReelModel(url: viewing.url, scenes: scenes))
            } actions: {
                Button("もう一度見る") { stage = .watch(WatchModel(url: viewing.url)) }
                Button("別の動画") { chooseAgain() }
            }
        case .reel(let viewing, let model):
            ReelView(model: model, mountain: viewing.mountain, stills: viewing.stills) {
                Button("山にもどる") { stage = .mountain(viewing) }
                Button("別の動画") { chooseAgain() }
            }
        }
    }

    private func chooseAgain() {
        stage = .choose
        MovieShelf.clear()
    }
}

#if DEBUG
#Preview {
    ContentView()
}
#endif
