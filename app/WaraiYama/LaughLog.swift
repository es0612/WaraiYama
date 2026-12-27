import Foundation

/// 1回見る間に、だれがいつ笑ったかの記録。
struct LaughLog: Equatable, Sendable {
    private(set) var laughs: [Laugh] = []

    /// 笑いを足す。まだ再生が始まっておらず、時刻が決まらないときは足さない。
    mutating func record(_ memberID: FamilyMember.ID, at time: Double) {
        guard time.isFinite, time >= 0 else { return }
        laughs.append(Laugh(time: time, memberID: memberID))
    }

    func mountain(duration: Double, members: [FamilyMember]) -> LaughMountain {
        LaughMountain(duration: duration, members: members, laughs: laughs)
    }
}
