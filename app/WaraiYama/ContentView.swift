import SwiftUI

struct ContentView: View {
    private enum Stage {
        case choose
        case watch(WatchModel)
        case mountain(URL, LaughMountain)
    }

    @AppStorage("family") private var family = Family()
    @State private var stage = Stage.choose

    var body: some View {
        switch stage {
        case .choose:
            ChooseView(family: $family) { stage = .watch(WatchModel(url: $0)) }
        case .watch(let model):
            WatchView(model: model, members: family.members) { mountain in
                stage = .mountain(model.url, mountain)
            } onQuit: {
                chooseAgain()
            }
        case .mountain(let url, let mountain):
            MountainView(mountain: mountain) {
                Button("もう一度見る") { stage = .watch(WatchModel(url: url)) }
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
