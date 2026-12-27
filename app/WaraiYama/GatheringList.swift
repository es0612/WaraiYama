import SwiftData
import SwiftUI

/// 見た会の一覧。選ぶと、元の動画を探してから開く。
struct GatheringList: View {
    let onOpen: (Gathering, URL) -> Void

    private struct Failure {
        let id: PersistentIdentifier
        let reason: MovieMissing
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \Gathering.watchedAt, order: .reverse) private var gatherings: [Gathering]
    @State private var opening: Gathering?
    @State private var failure: Failure?
    @State private var deleting: Gathering?

    var body: some View {
        if !gatherings.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("見た会")
                    .font(.system(.title2, design: .rounded).bold())
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 14, alignment: .top)], spacing: 14) {
                    ForEach(gatherings) { gathering in
                        GatheringCard(
                            gathering: gathering,
                            isOpening: opening == gathering,
                            missing: failure?.id == gathering.persistentModelID ? failure?.reason : nil,
                            onOpen: { opening = gathering },
                            onCancel: { opening = nil },
                            onDelete: { deleting = gathering }
                        )
                        .disabled(opening != nil && opening != gathering)
                    }
                }
            }
            .task(id: opening?.persistentModelID) { await open() }
            .confirmationDialog(
                "この会を消しますか？",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible,
                presenting: deleting
            ) { gathering in
                Button("会を消す", role: .destructive) { delete(gathering) }
                Button("やめる", role: .cancel) {}
            } message: { _ in
                Text("笑いの山が消えます。元の動画は写真アプリに残ります。")
            }
        }
    }

    private func open() async {
        guard let gathering = opening else { return }
        failure = nil
        do {
            let url = try await MovieFinder.takeOut(gathering.movieID, duration: gathering.duration)
            guard !Task.isCancelled else { return }
            onOpen(gathering, url)
        } catch {
            guard !Task.isCancelled else { return }
            failure = Failure(id: gathering.persistentModelID, reason: error)
        }
        opening = nil
    }

    private func delete(_ gathering: Gathering) {
        if opening == gathering { opening = nil }
        context.delete(gathering)
        try? context.save()
    }
}

struct GatheringCard: View {
    /// 画面の文字は日本語だけなので、iPad の言語によらず日付も日本語にする。
    private static let dateFormat = Date.FormatStyle(locale: Locale(identifier: "ja_JP"))
        .year().month(.wide).day().hour().minute()

    let gathering: Gathering
    let isOpening: Bool
    let missing: MovieMissing?
    let onOpen: () -> Void
    let onCancel: () -> Void
    let onDelete: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 0) {
                    cover
                    VStack(alignment: .leading, spacing: 4) {
                        Text(gathering.watchedAt, format: Self.dateFormat)
                            .font(.system(.headline, design: .rounded))
                        Text(gathering.names.joined(separator: "、"))
                            .font(.system(.body, design: .rounded))
                    }
                    .multilineTextAlignment(.leading)
                    .padding([.horizontal, .top], 16)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(isOpening)
            .accessibilityHint("わらいの山を開く")
            if let missing {
                VStack(alignment: .leading, spacing: 8) {
                    Text(missing.message)
                    if missing.canFixInSettings, let settings = URL(string: UIApplication.openSettingsURLString) {
                        Button("設定をひらく") { openURL(settings) }
                            .fontWeight(.bold)
                            .frame(minHeight: 44)
                    }
                }
                .font(.system(.body, design: .rounded))
                .padding([.horizontal, .top], 16)
            }
            HStack {
                if isOpening {
                    ProgressView()
                    Text("動画を読みこんでいる")
                    Spacer()
                    Button("やめる", action: onCancel)
                        .fontWeight(.bold)
                } else {
                    Spacer()
                    Button("この会を消す", systemImage: "trash", action: onDelete)
                        .labelStyle(.iconOnly)
                }
            }
            .font(.system(.body, design: .rounded))
            .frame(minHeight: 44)
            .padding(.horizontal, 16)
            .padding(.bottom, 4)
        }
        .buttonStyle(.borderless)
        .tint(.ink)
        .background(Color.card, in: .rect(cornerRadius: 14))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var cover: some View {
        Color.black.opacity(0.12)
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if let image = gathering.cover.flatMap(UIImage.init(data:)) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}
