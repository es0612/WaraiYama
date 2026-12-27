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

        print("✔ 許可 \(PHPhotoLibrary.authorizationStatus(for: .addOnly).rawValue) \(PHPhotoLibrary.authorizationStatus(for: .readWrite).rawValue)")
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

        let long = try await park(seconds: Int(sample.duration))
        let longStills = SceneStills(url: long)
        try await shot(MountainView(mountain: sample, stills: longStills) { Button("もう一度見る") {}; Button("別の動画") {} }, "10-mountain-sample", portrait)
        let shown = ReelModel(url: long, scenes: sample.scenes(above: 0.4))
        try await shot(ReelView(model: shown, mountain: sample, stills: longStills) { Button("山にもどる") {}; Button("別の動画") {} }, "11-reel-sample", portrait)
        try await shot(ReelView(model: ReelModel(url: long, scenes: sample.scenes(above: 0.4)), mountain: sample, stills: longStills) { Button("山にもどる") {}; Button("別の動画") {} }, "12-reel-sample-landscape", landscape)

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

    /// 見本の写真のための、公園でボールがはねる絵の動画（1秒に2枚）。
    private func park(seconds: Int) async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "park.mov")
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 960, AVVideoHeightKey: 540])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        try #require(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<(seconds * 2) {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(nil, 960, 540, kCVPixelFormatType_32BGRA, nil, &buffer)
            let pixels = try #require(buffer)
            CVPixelBufferLockBaseAddress(pixels, [])
            let context = try #require(CGContext(data: CVPixelBufferGetBaseAddress(pixels), width: 960, height: 540, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pixels), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue))
            func fill(_ r: Double, _ g: Double, _ b: Double) { context.setFillColor(red: r, green: g, blue: b, alpha: 1) }
            fill(0.62, 0.83, 0.93); context.fill(CGRect(x: 0, y: 0, width: 960, height: 540))
            fill(0.98, 0.85, 0.45); context.fillEllipse(in: CGRect(x: 760, y: 400, width: 90, height: 90))
            fill(0.45, 0.70, 0.42); context.fill(CGRect(x: 0, y: 0, width: 960, height: 190))
            fill(0.30, 0.52, 0.33); context.fillEllipse(in: CGRect(x: 60, y: 170, width: 220, height: 220))
            let t = Double(frame) / 2
            let x = 480 + 300 * sin(t / 9), y = 120 + 190 * abs(sin(t * 0.7))
            fill(0.89, 0.36, 0.27); context.fillEllipse(in: CGRect(x: x, y: y, width: 110, height: 110))
            CVPixelBufferUnlockBaseAddress(pixels, [])
            adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 2))
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(seconds), timescale: 1))
        await writer.finishWriting()
        return url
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
