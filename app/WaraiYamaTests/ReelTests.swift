import AVFoundation
import Photos
import Testing
@testable import WaraiYama

@MainActor
@Suite(.serialized)
struct ReelTests {
    private func scene(_ start: Double, _ end: Double) -> LaughMountain.Scene {
        LaughMountain.Scene(start: start, end: end, memberIDs: [0], peak: .init(time: start, height: 1))
    }

    private func export(_ scenes: [LaughMountain.Scene], from url: URL) async throws -> AVURLAsset {
        let file = try MovieShelf.newFile()
        try await Reel.export(try await Reel.compose(scenes, from: url), to: file) { _ in }
        return AVURLAsset(url: file)
    }

    @Test func 残す場面だけが順につながり音も入る() async throws {
        let source = try await TestMovie.make(seconds: 7, hasSound: true)
        let before = try Data(contentsOf: source)
        let reel = try await export([scene(1, 2), scene(4, 6)], from: source)
        #expect(abs(try await reel.load(.duration).seconds - 3) < 0.15)
        #expect(try await reel.loadTracks(withMediaType: .audio).count == 1)
        // 1秒目は元の1〜2秒、2秒目からは元の4〜6秒。
        for (time, second) in [(0.5, 1), (1.5, 4), (2.5, 5)] {
            let brightness = try await TestMovie.brightness(of: reel.url, at: time)
            #expect(abs(brightness - TestMovie.brightness(atSecond: second)) < 13, "\(time)秒")
        }
        #expect(try Data(contentsOf: source) == before)
    }

    @Test func 音のない動画でも作れる() async throws {
        let reel = try await export([scene(0, 1)], from: try await TestMovie.make(seconds: 2))
        #expect(try await reel.loadTracks(withMediaType: .audio).isEmpty)
    }

    @Test func 縦向きの動画は縦のまま() async throws {
        let turned = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: TestMovie.size.height, ty: 0)
        let reel = try await export([scene(0, 1)], from: try await TestMovie.make(seconds: 2, transform: turned))
        let track = try #require(try await reel.loadTracks(withMediaType: .video).first)
        let (size, transform) = try await track.load(.naturalSize, .preferredTransform)
        let shown = CGRect(origin: .zero, size: size).applying(transform)
        #expect(shown.width < shown.height)
    }

    @Test func 動画の終わりをはみ出す場面は切りつめる() async throws {
        let composition = try await Reel.compose([scene(1, 9)], from: try await TestMovie.make(seconds: 2))
        #expect(abs(composition.duration.seconds - 1) < 0.15)
    }

    @Test func 残す場面が無ければ作れないと分かる() async throws {
        let url = try await TestMovie.make(seconds: 1)
        await #expect(throws: ReelFailure.unreadable) { try await Reel.compose([], from: url) }
    }

    @Test func こわれた動画は作れないと分かる() async throws {
        let broken = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        try Data("これは動画ではない".utf8).write(to: broken)
        let model = ReelModel(url: broken, scenes: [scene(0, 1)])
        await model.prepare()
        #expect(model.phase == .failed(.unreadable))
    }

    @Test func 失敗の理由を分ける() {
        #expect(ReelFailure(AVError(.diskFull)) == .noSpace)
        #expect(ReelFailure(CocoaError(.fileWriteOutOfSpace)) == .noSpace)
        #expect(ReelFailure(ReelFailure.notAllowed) == .notAllowed)
        #expect(ReelFailure(AVError(.unknown)) == .unknown)
    }

    @Test func 場面の絵が取れる() async throws {
        let stills = SceneStills(url: try await TestMovie.make(seconds: 2))
        #expect(await stills.image(at: 1) != nil)
    }
}
