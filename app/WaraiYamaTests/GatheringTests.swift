import Foundation
import SwiftData
import Testing
@testable import WaraiYama

@MainActor
@Suite(.serialized)
struct GatheringTests {
    private let members = Family(size: 3, names: ["おねえ", "", "おや"]).members
    private let laughs = [Laugh(time: 30, memberID: 0), Laugh(time: 31, memberID: 2), Laugh(time: 80, memberID: 1)]

    private func container(at url: URL) throws -> ModelContainer {
        try ModelContainer(for: Gathering.self, configurations: ModelConfiguration(url: url))
    }

    @Test func 閉じて開きなおしても同じ山と水の高さになる() throws {
        let store = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        do {
            // 入れものを先に手放すと、中の書きこみ口が使えなくなる。
            let first = try container(at: store)
            let context = first.mainContext
            let gathering = Gathering(movieID: "movie", duration: 120, members: members, laughs: laughs)
            context.insert(gathering)
            gathering.waterLevel = 0.7
            try context.save()
            withExtendedLifetime(first) {}
        }
        let reopened = try container(at: store)
        let gathering = try #require(try reopened.mainContext.fetch(FetchDescriptor<Gathering>()).first)
        #expect(gathering.mountain == LaughMountain(duration: 120, members: members, laughs: laughs))
        #expect(gathering.waterLevel == 0.7)
        #expect(gathering.movieID == "movie")
    }

    @Test func 会を消すと一覧からなくなる() throws {
        let store = try ModelContainer(for: Gathering.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = store.mainContext
        let kept = Gathering(movieID: "a", duration: 10, members: members, laughs: laughs)
        let deleted = Gathering(movieID: "b", duration: 10, members: members, laughs: laughs)
        context.insert(kept)
        context.insert(deleted)
        try context.save()
        context.delete(deleted)
        try context.save()
        #expect(try context.fetch(FetchDescriptor<Gathering>()).map(\.movieID) == ["a"])
    }

    @Test func 日付は日本語で出す() {
        let gathering = Gathering(watchedAt: Date(timeIntervalSince1970: 1_798_300_800), movieID: nil, duration: 10, members: members, laughs: laughs)
        #expect(gathering.dateText.hasPrefix("2026年12月2"))
    }

    @Test func 動画の番号が無ければ見つからないと分かる() async {
        await #expect(throws: MovieMissing.gone) { try await MovieFinder.takeOut(nil, duration: 10) }
    }

    @Test func 開けない理由ごとに設定へ案内するかを分ける() {
        #expect(MovieMissing.notAllowed.canFixInSettings)
        #expect(MovieMissing.goneOrNotShared.canFixInSettings)
        #expect(!MovieMissing.gone.canFixInSettings)
    }
}
