import Foundation
import Testing
@testable import WaraiYama

struct LaughLogTests {
    @Test func 四人が同時にたたいても全部残る() {
        var log = LaughLog()
        for id in 0..<4 { log.record(id, at: 12.5) }
        #expect(log.laughs == (0..<4).map { Laugh(time: 12.5, memberID: $0) })
    }

    @Test(arguments: [Double.nan, .infinity, -1])
    func 時刻が決まらないときは残さない(time: Double) {
        var log = LaughLog()
        log.record(0, at: time)
        #expect(log.laughs.isEmpty)
    }

    @Test func 記録から山ができる() {
        var log = LaughLog()
        for id in 0..<2 { log.record(id, at: 30) }
        let mountain = log.mountain(duration: 60, members: Family(size: 2).members)
        let scenes = mountain.scenes(above: 0.4)
        #expect(scenes.count == 1)
        #expect(scenes.first.map(mountain.laughedText) == "全員わらった")
    }
}

struct FamilyTests {
    @Test(arguments: [(1, 2), (2, 2), (4, 4), (9, 4)])
    func 人数は2人から4人(size: Int, expected: Int) {
        #expect(Family(size: size).members.count == expected)
    }

    @Test func 名前が空なら角の色で呼ぶ() {
        let family = Family(size: 2, names: ["  ", "はは"])
        #expect(family.members.map(\.name) == ["ピンク", "はは"])
    }

    @Test func 人数を減らして戻しても名前が残る() {
        var family = Family(size: 4)
        family.rename(3, to: "ちち")
        family.resize(to: 2)
        #expect(family.members.count == 2)
        family.resize(to: 4)
        #expect(family.members.last?.name == "ちち")
    }

    @Test func 残した文字列から元に戻る() {
        let family = Family(size: 3, names: ["あね", "", "「\"おとうと\"」"])
        #expect(Family(rawValue: family.rawValue) == family)
    }

    @Test(arguments: ["", "こわれた文字", "{}"])
    func 読めない文字列は使わない(rawValue: String) {
        #expect(Family(rawValue: rawValue) == nil)
    }

    @Test func 残した中身が足りなくても落ちない() {
        let family = Family(rawValue: #"{"size":99,"names":["あね"]}"#)
        #expect(family?.members.map(\.name) == ["あね", "あお", "オレンジ", "むらさき"])
    }

    @Test func 角は人ごとに違い2人なら下を使う() {
        #expect(Set((0..<4).map(Corner.of)).count == 4)
        #expect((0..<2).map(Corner.of).allSatisfy { !$0.isTop })
    }
}
