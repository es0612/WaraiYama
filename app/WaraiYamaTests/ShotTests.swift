import AVFoundation
import Photos
import SwiftUI
import Testing
import UIKit
@testable import WaraiYama

@MainActor
@Suite(.serialized)
struct ShotTests {
    private let landscape = CGSize(width: 1194, height: 834)
    private let portrait = CGSize(width: 834, height: 1194)

    @Test func reel() async throws {
        let sample = LaughMountain.sample
        let url = try await TestMovie.make(seconds: 7, hasSound: true)
        let mountain = LaughMountain(duration: 7, members: sample.members, laughs: [
            Laugh(time: 3, memberID: sample.members[0].id), Laugh(time: 3.2, memberID: sample.members[1].id),
        ])
        let stills = SceneStills(url: url)
        try await shot(MountainView(mountain: mountain, stills: stills) { Button("もう一度見る") {}; Button("別の動画") {} }, "01-mountain", landscape)
        try await shot(MountainView(mountain: sample, stills: stills) { Button("もう一度見る") {}; Button("別の動画") {} }, "02-mountain-portrait", portrait)

        let scenes = mountain.scenes(above: 0.4)
        let model = ReelModel(url: url, scenes: scenes)
        let window = try show(ReelView(model: model, mountain: mountain, stills: stills) { Button("山にもどる") {}; Button("別の動画") {} }, landscape)
        try await wait { model.phase == .ready }
        try await Task.sleep(for: .seconds(1))
        try save(window, "03-ready")
        model.player.play()
        try await wait { model.player.currentTime().seconds > 0.5 }

        let before = PHAsset.fetchAssets(with: .video, options: nil).count
        model.save()
        #expect(model.saving != .notYet)
        try save(window, "04-saving")
        try await wait { if case .inProgress = model.saving { false } else { true } }
        #expect(model.saving == .done)
        #expect(PHAsset.fetchAssets(with: .video, options: nil).count == before + 1)
        #expect(FileManager.default.fileExists(atPath: url.path()))
        try await Task.sleep(for: .milliseconds(500))
        try save(window, "05-done")

        let many = ReelModel(url: url, scenes: sample.scenes(above: 0.4))
        try await shot(ReelView(model: many, mountain: sample, stills: stills) { Button("山にもどる") {}; Button("別の動画") {} }, "06-portrait-dark", portrait, dark: true)
        let ready = ReelModel(url: url, scenes: scenes)
        try await shot(ReelView(model: ready, mountain: mountain, stills: stills) { Button("山にもどる") {}; Button("別の動画") {} }, "07-large", CGSize(width: 375, height: 1100), size: .accessibility2)

        let broken = FileManager.default.temporaryDirectory.appending(path: "broken.mov")
        try Data("これは動画ではない".utf8).write(to: broken)
        let bad = ReelModel(url: broken, scenes: scenes)
        try await shot(ReelView(model: bad, mountain: mountain, stills: nil) { Button("山にもどる") {}; Button("別の動画") {} }, "08-unreadable", landscape)
        #expect(bad.phase == .failed(.unreadable), "\(bad.phase)")

        try await shot(VStack(alignment: .leading, spacing: 40) {
            SavePanel(saving: .inProgress(0.6)) {}
            SavePanel(saving: .failed(.notAllowed)) {}
            SavePanel(saving: .failed(.noSpace)) {}
        }.padding(40).background(Color.ground), "09-panels", landscape)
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
}
