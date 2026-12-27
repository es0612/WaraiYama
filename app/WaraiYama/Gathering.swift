import Foundation
import SwiftData

/// 家族で動画を1本見た会。動画そのものは写真アプリに置いたままにして、ここには残さない。
@Model
final class Gathering {
    private(set) var watchedAt: Date
    /// 写真アプリの中で、見た動画を探すための番号。
    private(set) var movieID: String?
    /// 動画の長さ（秒）。
    private(set) var duration: Double
    /// 家族の名前。並びの番号が、家族の番号になる。
    private(set) var names: [String]
    /// たたいた時刻（秒）と、たたいた人の番号。同じ並びで残す。
    private(set) var laughTimes: [Double]
    private(set) var laughMembers: [Int]
    var waterLevel: Double
    /// 一覧に出す絵。
    @Attribute(.externalStorage) var cover: Data?

    /// `laughs` には、山にする前の、たたいたままの時刻を渡す。
    init(watchedAt: Date = .now, movieID: String?, duration: Double, members: [FamilyMember], laughs: [Laugh], waterLevel: Double = 0.4) {
        self.watchedAt = watchedAt
        self.movieID = movieID
        self.duration = duration
        names = members.map(\.name)
        laughTimes = laughs.map(\.time)
        laughMembers = laughs.map(\.memberID)
        self.waterLevel = waterLevel
    }

    /// 画面の文字は日本語だけなので、iPad の言語によらず日付も日本語にする。
    var dateText: String {
        watchedAt.formatted(
            Date.FormatStyle(locale: Locale(identifier: "ja_JP")).year().month(.wide).day().hour().minute()
        )
    }

    var mountain: LaughMountain {
        LaughMountain(
            duration: duration,
            members: names.enumerated().map { FamilyMember(id: $0.offset, name: $0.element) },
            laughs: zip(laughTimes, laughMembers).map { Laugh(time: $0, memberID: $1) }
        )
    }
}
