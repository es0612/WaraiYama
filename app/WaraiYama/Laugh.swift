import Foundation

/// 一緒に動画を見る家族。
struct FamilyMember: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
}

/// 動画を見ている間に、だれかが笑って画面をたたいた記録。
struct Laugh: Hashable, Sendable {
    /// たたいたときの、動画の中の時刻（秒）。
    let time: Double
    let memberID: FamilyMember.ID
}
