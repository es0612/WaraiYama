import AVFoundation
import Photos
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import WaraiYama

@MainActor
@Suite(.serialized)
struct ShotTests {
    private let landscape = CGSize(width: 1194, height: 834)
    private let portrait = CGSize(width: 834, height: 1194)

    @Test(.timeLimit(.minutes(3))) func photos() async throws {
        let sample = LaughMountain.sample
        let long = try await park(seconds: Int(sample.duration))
        print("✔ 許可 \(PHPhotoLibrary.authorizationStatus(for: .addOnly).rawValue) \(PHPhotoLibrary.authorizationStatus(for: .readWrite).rawValue)")

        try #require(PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized)
        // できあがりを写真アプリに保存する。
        let before = PHAsset.fetchAssets(with: .video, options: nil).count
        let reel = ReelModel(url: long, scenes: sample.scenes(above: 0.4))
        await reel.prepare()
        print("✔ ここまで reel.save()"); reel.save()
        try await wait { if case .inProgress = reel.saving { false } else { true } }
        #expect(reel.saving == .done)
        #expect(PHAsset.fetchAssets(with: .video, options: nil).count == before + 1)
        #expect(FileManager.default.fileExists(atPath: long.path()))

        // 写真アプリの動画を、番号で探して開く。
        print("✔ ここまで var id = "); var id = ""
        try await PHPhotoLibrary.shared().performChanges {
            id = PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL: long)?.placeholderForCreatedAsset?.localIdentifier ?? ""
        }
        print("✔ ここまで let found = tr"); let found = try await MovieFinder.takeOut(id, duration: sample.duration)
        #expect(FileManager.default.fileExists(atPath: found.path()))
        print("✔ ここまで await #expect("); await #expect(throws: MovieMissing.changed) { try await MovieFinder.takeOut(id, duration: 30) }
        await #expect(throws: MovieMissing.gone) { try await MovieFinder.takeOut("00000000-0000-0000-0000-000000000000/L0/001", duration: 30) }

    }

    @Test(.timeLimit(.minutes(4))) func shelf() async throws {
        let sample = LaughMountain.sample
        let long = try await park(seconds: Int(sample.duration))
        let stills = SceneStills(url: long)
        let id = "movie"
        let store = try ModelContainer(for: Gathering.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let family = Family(names: ["おねえ", "おとうと", "すえっこ", "おや"]).members
        for (index, day) in [0.0, 3, 9].enumerated() {
            let laughs = sample.laughs.map { Laugh(time: $0.time + LaughMountain.lead, memberID: $0.memberID) }
            let gathering = Gathering(watchedAt: .now.addingTimeInterval(-day * 86_400), movieID: index == 1 ? nil : id, duration: sample.duration, members: family, laughs: laughs)
            store.mainContext.insert(gathering)
            #expect(gathering.mountain.laughs == sample.laughs)
            let image = try #require(await stills.image(at: [50, 113, 190][index]))
            gathering.cover = UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
        }
        try store.mainContext.save()
        func choose() -> some View {
            ChooseView(family: .constant(Family(names: ["おねえ", "おとうと", "すえっこ", "おや"])), onChoose: { _, _ in }, onOpen: { _, _ in }).modelContainer(store)
        }
        try await shot(choose(), "20-shelf", portrait)
        try await shot(choose(), "21-shelf-dark", CGSize(width: 1194, height: 1300), dark: true)
        try await shot(choose(), "22-shelf-large", CGSize(width: 375, height: 2400), size: .accessibility2)
        let all = try store.mainContext.fetch(FetchDescriptor<Gathering>())
        func card(_ missing: MovieMissing?, _ opening: Bool = false) -> some View {
            GatheringCard(gathering: all[0], isOpening: opening, missing: missing, onOpen: {}, onCancel: {}, onDelete: {}).frame(width: 330)
        }
        try await shot(HStack(alignment: .top, spacing: 20) { card(nil, true); card(.gone); card(.goneOrNotShared) }.padding(20).foregroundStyle(Color.ink).background(Color.ground), "23-cards", landscape)

        // アプリの画面の流れ：会を開くと山が出る。
        let window = try show(ContentView().modelContainer(store), portrait)
        try await Task.sleep(for: .seconds(1))
        try save(window, "24-app")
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
