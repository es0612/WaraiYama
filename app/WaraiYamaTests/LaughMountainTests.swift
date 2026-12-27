import Foundation
import Testing
@testable import WaraiYama

struct LaughMountainTests {
    private let family = (0..<4).map { FamilyMember(id: $0, name: "家族\($0)") }

    private func mountain(_ laughs: (Double, Int)..., duration: Double = 120) -> LaughMountain {
        LaughMountain(duration: duration, members: family, laughs: laughs.map { Laugh(time: $0.0, memberID: $0.1) })
    }

    private func height(at time: Double, in mountain: LaughMountain) -> Double? {
        mountain.points.first { $0.time == time }?.height
    }

    // MARK: 山の高さ

    @Test func ひとりが連打しても1回笑った人と同じ高さ() throws {
        let mountain = mountain((30, 0), (30, 0), (30, 0), (30, 0), (80, 1))
        let mashed = try #require(height(at: 28, in: mountain))
        let once = try #require(height(at: 78, in: mountain))
        #expect(abs(mashed - once) < 0.001)
    }

    @Test func 笑った人数が多いほど高い() throws {
        let mountain = mountain((30, 0), (80, 0), (80, 1), (80, 2), (80, 3))
        let alone = try #require(height(at: 28, in: mountain))
        #expect(height(at: 78, in: mountain) == 1)
        #expect(abs(alone - 0.25) < 0.001)
    }

    @Test func 山はたたいた時刻より前にできる() {
        let top = mountain((30, 0)).points.max { $0.height < $1.height }
        #expect(top?.time == 30 - LaughMountain.lead)
    }

    @Test func 始まってすぐたたいても動画の外に出ない() {
        let mountain = mountain((0.5, 0))
        #expect(mountain.laughs.map(\.time) == [0])
        #expect(mountain.scenes(above: 0.5).first?.start == 0)
    }

    // MARK: 残す場面

    @Test func 水を上げると低い山が沈んで短くなる() {
        let mountain = mountain((30, 0), (80, 0), (80, 1), (80, 2), (80, 3))
        let low = mountain.scenes(above: 0.1)
        let high = mountain.scenes(above: 0.5)
        #expect(low.count == 2)
        #expect(high.count == 1)
        #expect(high.totalLength < low.totalLength)
        #expect(high.first.map { $0.start < 78 && 78 < $0.end } == true)
    }

    @Test func 近い山は1つの場面にまとまる() {
        let near = mountain((30, 0), (36, 1)).scenes(above: 0.8)
        #expect(near.count == 1)
        #expect(near.first?.memberIDs == [0, 1])
        #expect(mountain((30, 0), (50, 1)).scenes(above: 0.8).count == 2)
    }

    @Test func 場面は動画の長さをはみ出さない() {
        let scene = mountain((120, 0), duration: 120).scenes(above: 0.1).first
        #expect(scene?.end == 120)
    }

    @Test func いちばん高い山は水をいっぱいに上げても残る() {
        #expect(mountain((30, 0), (80, 0), (80, 1)).scenes(above: 1).count == 1)
    }

    @Test func だれもたたかなければ場面は無い() {
        let mountain = mountain()
        #expect(mountain.scenes(above: 0.05).isEmpty)
        #expect(mountain.points.allSatisfy { $0.height == 0 })
    }

    @Test func 長さが0の動画でも落ちない() {
        #expect(mountain(duration: 0).scenes(above: 0.4).isEmpty)
    }

    @Test func 場面の頂上は水の高さを変えても動かない() {
        let mountain = mountain((30, 0), (80, 0), (80, 1), (81, 2))
        let low = mountain.scenes(above: 0.1).last?.peak
        #expect(low?.height == 1)
        #expect(low == mountain.scenes(above: 0.9).last?.peak)
    }

    @Test func まとめた場面の頂上は高いほう() {
        // 水が高いので山は2つに割れるが、前後の余白が重なって1つになる。
        let mountain = mountain((30, 0), (30, 1), (36, 2))
        let scenes = mountain.scenes(above: 0.45)
        #expect(scenes.count == 1)
        #expect(scenes.first?.peak.time == 28)
    }

    // MARK: 笑った人数

    @Test func 家族がそろって笑った場面は全員と書く() throws {
        let mountain = mountain((80, 0), (81, 1), (82, 2), (82, 3), (82, 3))
        let scene = try #require(mountain.scenes(above: 0.4).first)
        #expect(mountain.laughedText(for: scene) == "全員わらった")
    }

    @Test func 一部だけなら同じ人は1人と数える() throws {
        let mountain = mountain((80, 0), (81, 0), (82, 2))
        let scene = try #require(mountain.scenes(above: 0.4).first)
        #expect(mountain.laughedText(for: scene) == "2人わらった")
    }

    // MARK: 時刻

    @Test(arguments: [(0.0, "0:00"), (5.4, "0:05"), (59.6, "1:00"), (240, "4:00"), (3661, "61:01")])
    func 秒を時計の形にする(seconds: Double, text: String) {
        #expect(seconds.clockText == text)
    }

    @Test func サンプルは水の高さで場面の数が変わる() {
        #expect(LaughMountain.sample.scenes(above: 0.4).count == 4)
        #expect(LaughMountain.sample.scenes(above: 0.8).count == 3)
    }
}
