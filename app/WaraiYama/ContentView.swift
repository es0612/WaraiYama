import SwiftData
import SwiftUI

struct ContentView: View {
    /// 見終わった動画と、その笑いの山。
    private struct Viewing {
        let url: URL
        let movieID: String?
        let mountain: LaughMountain
        let stills: SceneStills
        /// 残してある会。だれも笑わなかったときは残さない。
        let gathering: Gathering?
    }

    private enum Stage {
        case choose
        case watch(WatchModel, movieID: String?)
        case mountain(Viewing)
        case reel(Viewing, ReelModel)
    }

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("family") private var family = Family()
    @State private var stage = Stage.choose

    var body: some View {
        screen
            .onChange(of: scenePhase) { _, phase in
                // つまみを動かしたあとすぐに閉じても、水の高さが残るようにする。
                if phase != .active { try? context.save() }
            }
    }

    @ViewBuilder
    private var screen: some View {
        switch stage {
        case .choose:
            ChooseView(family: $family) { url, movieID in
                stage = .watch(WatchModel(url: url), movieID: movieID)
            } onOpen: { gathering, url in
                stage = .mountain(Viewing(
                    url: url, movieID: gathering.movieID, mountain: gathering.mountain,
                    stills: SceneStills(url: url), gathering: gathering
                ))
            }
        case .watch(let model, let movieID):
            WatchView(model: model, members: family.members) { mountain in
                finish(model, movieID: movieID, mountain: mountain)
            } onQuit: {
                chooseAgain()
            }
        case .mountain(let viewing):
            MountainView(mountain: viewing.mountain, waterLevel: waterLevel(of: viewing), stills: viewing.stills) { scenes in
                stage = .reel(viewing, ReelModel(url: viewing.url, scenes: scenes))
            } actions: {
                Button("もう一度見る") { stage = .watch(WatchModel(url: viewing.url), movieID: viewing.movieID) }
                Button("別の動画") { chooseAgain() }
            }
        case .reel(let viewing, let model):
            ReelView(model: model, mountain: viewing.mountain, stills: viewing.stills) {
                Button("山にもどる") { stage = .mountain(viewing) }
                Button("別の動画") { chooseAgain() }
            }
        }
    }

    private func waterLevel(of viewing: Viewing) -> Binding<Double> {
        guard let gathering = viewing.gathering else { return .constant(0.4) }
        return Bindable(gathering).waterLevel
    }

    /// 見終わった会を残して、山を見せる。
    private func finish(_ model: WatchModel, movieID: String?, mountain: LaughMountain) {
        let stills = SceneStills(url: model.url)
        var gathering: Gathering?
        if !mountain.laughs.isEmpty {
            let new = Gathering(
                movieID: movieID, duration: mountain.duration, members: mountain.members, laughs: model.log.laughs
            )
            context.insert(new)
            try? context.save()
            gathering = new
            Task { await addCover(to: new, from: stills) }
        }
        stage = .mountain(Viewing(
            url: model.url, movieID: movieID, mountain: mountain, stills: stills, gathering: gathering
        ))
    }

    /// いちばん笑った場面の絵を、一覧の絵にする。
    private func addCover(to gathering: Gathering, from stills: SceneStills) async {
        guard let peak = gathering.mountain.points.max(by: { $0.height < $1.height }),
              let image = await stills.image(at: peak.time) else { return }
        gathering.cover = UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
        try? context.save()
    }

    private func chooseAgain() {
        try? context.save()
        stage = .choose
        MovieShelf.clear()
    }
}

#if DEBUG
#Preview {
    ContentView()
        .modelContainer(for: Gathering.self, inMemory: true)
}
#endif
