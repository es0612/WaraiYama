import AVFoundation
import SwiftUI
import Testing
import UIKit
@testable import WaraiYama

@MainActor
@Suite(.serialized)
struct ShotTests {
    private let landscape = CGSize(width: 1194, height: 834)
    private let portrait = CGSize(width: 834, height: 1194)

    @Test func shots() async throws {
        let sample = LaughMountain.sample
        try await shot(ChooseView(family: .constant(Family(names: ["おねえ", "おとうと"]))) { _ in }, "01-choose", landscape)
        try await shot(ChooseView(family: .constant(Family(size: 2))) { _ in }, "02-choose-dark", portrait, dark: true)
        try await shot(ChooseView(family: .constant(Family())) { _ in }, "03-choose-large", portrait, size: .accessibility2)
        try await shot(MountainView(mountain: sample) { Button("もう一度見る") {}; Button("別の動画") {} }, "04-mountain", landscape)
        try await shot(MountainView(mountain: sample) { Button("もう一度見る") {}; Button("別の動画") {} }, "05-mountain-large", CGSize(width: 375, height: 1000), size: .accessibility2)
    }

    @Test func watch() async throws {
        let url = try await movie(seconds: 6)
        let family = Family(names: ["おねえ", "おとうと", "すえっこ", "おや"]).members
        let model = WatchModel(url: url)
        var result: LaughMountain?
        let window = try show(WatchView(model: model, members: family, onFinish: { result = $0 }, onQuit: {}), landscape)
        try await wait { model.phase == .ready }
        try save(window, "06-ready")
        model.laugh(0)
        #expect(model.log.laughs.isEmpty)
        model.play()
        try await wait { model.time > 1 }
        // 4 つの角を、画面の部品に指が触れたときと同じ入口でたたく。
        let pads = touchViews(in: window)
        #expect(pads.count == 4)
        pads.forEach { $0.touchesBegan([], with: nil) }
        try await Task.sleep(for: .milliseconds(150))
        try save(window, "07-playing")
        #expect(model.log.laughs.count == 4)
        #expect(Set(model.log.laughs.map(\.memberID)).count == 4)
        // 角のまんなかを押したとき、その面に届くか。
        for point in [CGPoint(x: 40, y: 40), CGPoint(x: 1150, y: 40), CGPoint(x: 40, y: 790), CGPoint(x: 1150, y: 790)] {
            let hit = window.hitTest(point, with: nil)
            #expect(hit.map { String(describing: type(of: $0)).contains("TouchView") } == true, "\(point) \(String(describing: hit))")
        }
        model.pause()
        try await Task.sleep(for: .milliseconds(1200))
        #expect(model.phase == .paused)
        try save(window, "08-paused")
        model.laugh(1)
        #expect(model.log.laughs.count == 4)
        model.play()
        try await wait { result != nil }
        #expect(result != nil, "\(model.phase) \(model.time) \(model.duration)")
        let mountain = try #require(result)
        #expect(abs(mountain.duration - 6) < 0.2)
        #expect(mountain.laughedText(for: try #require(mountain.scenes(above: 0.4).first)) == "全員わらった")

        // もう一度見る（はじめから）
        let again = WatchModel(url: url)
        let second = try show(WatchView(model: again, members: Array(family.prefix(2)), onFinish: { _ in }, onQuit: {}), portrait)
        try await wait { again.phase == .ready }
        again.play()
        try await wait { again.time > 1 }
        again.laugh(0)
        await again.restart()
        #expect(again.log.laughs.isEmpty)
        #expect(again.time < 1)
        try await Task.sleep(for: .milliseconds(500))
        try save(second, "09-portrait-two")
        again.stop()
    }

    @Test func こわれた動画() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "broken.mov")
        try Data("これは動画ではない".utf8).write(to: url)
        let model = WatchModel(url: url)
        let window = try show(WatchView(model: model, members: Family().members, onFinish: { _ in }, onQuit: {}), landscape)
        try await wait { model.phase == .failed }
        try await Task.sleep(for: .milliseconds(300))
        try save(window, "10-failed")
    }

    private func touchViews(in view: UIView) -> [UIView] {
        view.subviews.flatMap { sub in
            (String(describing: type(of: sub)) == "TouchView" ? [sub] : []) + touchViews(in: sub)
        }
    }

    private func wait(_ done: () -> Bool) async throws {
        for _ in 0..<300 where !done() { try await Task.sleep(for: .milliseconds(100)) }
        #expect(done())
    }

    private func shot(_ view: some View, _ name: String, _ size: CGSize, dark: Bool = false, size type: DynamicTypeSize = .large) async throws {
        let window = try show(view.dynamicTypeSize(type), size)
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        try await Task.sleep(for: .seconds(1))
        try save(window, name)
    }

    private func show(_ view: some View, _ size: CGSize) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        window.frame = CGRect(origin: .zero, size: size)
        return window
    }

    private func save(_ window: UIWindow, _ name: String) throws {
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: URL(fileURLWithPath: "/tmp/shots/\(name).png"))
    }

    private func movie(seconds: Int) async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 640, AVVideoHeightKey: 360,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 640, kCVPixelBufferHeightKey as String: 360,
        ])
        writer.add(input)
        #expect(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<(seconds * 10) {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(nil, 640, 360, kCVPixelFormatType_32BGRA, nil, &buffer)
            let pixels = try #require(buffer)
            CVPixelBufferLockBaseAddress(pixels, [])
            memset(CVPixelBufferGetBaseAddress(pixels), Int32(60 + frame * 2), CVPixelBufferGetDataSize(pixels))
            CVPixelBufferUnlockBaseAddress(pixels, [])
            adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 10))
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(seconds), timescale: 1))
        await writer.finishWriting()
        return url
    }
}
