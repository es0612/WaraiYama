import Foundation

/// 笑った人数を、動画の時間に沿って山にしたもの。
struct LaughMountain: Equatable, Sendable {
    /// たたくのは笑ったあとなので、山をこの秒数だけ前にずらす。
    static let lead = 2.0
    /// 1回の笑いが広がる幅（秒）。
    static let spread = 3.0
    /// 山の高さを計算する間隔（秒）。
    static let step = 0.25
    /// 残す場面の前と後に足す秒数。笑う前のきっかけが切れないよう、前を長くする。
    static let leadIn = 2.0
    static let leadOut = 1.0

    struct Point: Equatable, Sendable {
        let time: Double
        /// いちばん高い山を1とした高さ。
        let height: Double
    }

    /// 水の上に出て、残す場面。
    struct Scene: Equatable, Sendable {
        var start: Double
        var end: Double
        var memberIDs: Set<FamilyMember.ID>
        /// 場面の中でいちばん高い所。水の高さを変えても動かないので、場面の絵と見分けに使う。
        var peak: Point

        var length: Double { end - start }
    }

    /// 動画の長さ（秒）。
    let duration: Double
    let members: [FamilyMember]
    /// 動画の中の時刻に直した笑い。たたいた時刻から `lead` だけ前。
    let laughs: [Laugh]
    let points: [Point]

    init(duration: Double, members: [FamilyMember], laughs: [Laugh]) {
        self.duration = duration
        self.members = members
        let shifted = laughs.map {
            Laugh(time: min(max($0.time - Self.lead, 0), duration), memberID: $0.memberID)
        }
        self.laughs = shifted

        let timesByMember = Dictionary(grouping: shifted, by: \.memberID).values.map { $0.map(\.time) }
        var times = Array(stride(from: 0, to: duration, by: Self.step))
        times.append(duration)
        // 人ごとにいちばん近い笑いだけを足す。連打しても、ひとり分より高くならない。
        let raw = times.map { time in
            timesByMember.reduce(0) { sum, laughTimes in
                let nearest = laughTimes.map { abs($0 - time) }.min() ?? .infinity
                return sum + exp(-pow(nearest / Self.spread, 2))
            }
        }
        let highest = raw.max() ?? 0
        points = zip(times, raw).map { Point(time: $0, height: highest > 0 ? $1 / highest : 0) }
    }

    /// 水の高さ（0〜1）より上に出ている場面。重なる場面は1つにまとめる。
    func scenes(above waterLevel: Double) -> [Scene] {
        guard !laughs.isEmpty else { return [] }
        var scenes: [Scene] = []
        for exposed in points.split(whereSeparator: { $0.height < waterLevel }) {
            guard let first = exposed.first, let last = exposed.last else { continue }
            let near = (first.time - Self.spread)...(last.time + Self.spread)
            var next = Scene(
                start: max(0, first.time - Self.leadIn),
                end: min(duration, last.time + Self.leadOut),
                memberIDs: Set(laughs.filter { near.contains($0.time) }.map(\.memberID)),
                peak: exposed.reduce(first) { $1.height > $0.height ? $1 : $0 }
            )
            if let previous = scenes.last, next.start <= previous.end {
                next.start = previous.start
                next.memberIDs.formUnion(previous.memberIDs)
                if previous.peak.height >= next.peak.height { next.peak = previous.peak }
                scenes.removeLast()
            }
            scenes.append(next)
        }
        return scenes
    }

    /// 場面で笑った人数の書き方。
    func laughedText(for scene: Scene) -> String {
        members.count > 1 && members.allSatisfy { scene.memberIDs.contains($0.id) }
            ? "全員わらった"
            : "\(scene.memberIDs.count)人わらった"
    }
}

extension [LaughMountain.Scene] {
    /// つないだときの長さ（秒）。
    var totalLength: Double {
        reduce(0) { $0 + $1.length }
    }
}

extension Double {
    /// 秒を「1:05」の形にする。
    var clockText: String {
        let seconds = Int(rounded())
        return "\(seconds / 60):" + (seconds % 60 < 10 ? "0" : "") + "\(seconds % 60)"
    }
}
