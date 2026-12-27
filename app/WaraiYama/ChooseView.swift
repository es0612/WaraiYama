import PhotosUI
import SwiftUI

/// 見る動画と、一緒に見る家族を決める画面。
struct ChooseView: View {
    @Binding var family: Family
    /// 選んだ動画の写しと、写真アプリの中での番号。
    let onChoose: (URL, String?) -> Void
    /// 前に見た会を開くとき。
    let onOpen: (Gathering, URL) -> Void

    private enum Progress {
        case idle, loading, failed
    }

    @State private var item: PhotosPickerItem?
    @State private var progress = Progress.idle

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("わらい山")
                        .font(.system(.largeTitle, design: .rounded).bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("動画をみんなで見て、笑ったら自分の角をたたく。みんなが笑ったところだけが残る。")
                        .font(.system(.title3, design: .rounded))
                }
                movie
                FamilyEditor(family: $family)
                GatheringList(onOpen: onOpen)
            }
            .padding(24)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Color.ink)
        .background(Color.ground, ignoresSafeAreaEdges: .all)
        .task(id: item) { await load() }
    }

    private var movie: some View {
        VStack(alignment: .leading, spacing: 12) {
            if progress == .loading {
                HStack(spacing: 16) {
                    ProgressView()
                    Text("動画を読みこんでいる")
                    Button("やめる") { item = nil }
                        .buttonStyle(SoftButtonStyle())
                }
                .frame(minHeight: 60)
            } else {
                PhotosPicker(selection: $item, matching: .videos, preferredItemEncoding: .current, photoLibrary: .shared()) {
                    Label("動画をえらぶ", systemImage: "film")
                }
                .buttonStyle(MainButtonStyle())
            }
            Text(progress == .failed
                ? "この動画は読みこめなかった。もう一度えらぶか、別の動画をためしてください。"
                : "元の動画は変わりません。動画がこの iPad の外に出ることもありません。")
        }
        .font(.system(.body, design: .rounded))
    }

    private func load() async {
        guard let item else {
            if progress == .loading { progress = .idle }
            return
        }
        progress = .loading
        let movie = try? await item.loadTransferable(type: PickedMovie.self)
        guard !Task.isCancelled else { return }
        if let movie {
            onChoose(movie.url, item.itemIdentifier)
        } else {
            progress = .failed
            // 同じ動画をもう一度えらべるようにする。
            self.item = nil
        }
    }
}

/// 家族の人数と名前。
private struct FamilyEditor: View {
    @Binding var family: Family

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("だれと見る？")
                .font(.system(.title2, design: .rounded).bold())
                .accessibilityAddTraits(.isHeader)
            Picker("人数", selection: Binding(get: { family.size }, set: { family.resize(to: $0) })) {
                ForEach(Array(Family.sizes), id: \.self) { Text("\($0)人").tag($0) }
            }
            .pickerStyle(.segmented)
            ForEach(0..<family.size, id: \.self) { index in
                HStack(spacing: 14) {
                    Circle()
                        .fill(Color.member(index))
                        .frame(width: 24, height: 24)
                        .accessibilityHidden(true)
                    TextField(
                        "\(index + 1)人目の名前",
                        text: Binding(get: { family.names[index] }, set: { family.rename(index, to: $0) }),
                        prompt: Text(Family.defaultNames[index]).foregroundStyle(Color.ink.opacity(0.65))
                    )
                    .textFieldStyle(.plain)
                    .submitLabel(.done)
                    .accessibilityLabel("\(index + 1)人目の名前")
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(Color.ground, in: .rect(cornerRadius: 12))
            }
        }
        .font(.system(.body, design: .rounded))
        .padding(20)
        .background(Color.card, in: .rect(cornerRadius: 18))
    }
}

#if DEBUG
#Preview {
    @Previewable @State var family = Family()
    ChooseView(family: $family, onChoose: { _, _ in }, onOpen: { _, _ in })
        .modelContainer(for: Gathering.self, inMemory: true)
}
#endif
