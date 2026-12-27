import SwiftUI
import Testing
import UIKit
@testable import WaraiYama

@MainActor
struct ShotTests {
    @Test func shots() async throws {
        let sample = LaughMountain.sample
        let empty = LaughMountain(duration: 240, members: sample.members, laughs: [])
        let portrait = CGSize(width: 834, height: 1194), landscape = CGSize(width: 1194, height: 834)
        try await shot(MountainView(mountain: sample), "01-landscape", landscape)
        try await shot(MountainView(mountain: sample), "02-portrait", portrait)
        try await shot(MountainView(mountain: sample, waterLevel: 0.8), "03-high-water", landscape)
        try await shot(MountainView(mountain: sample, waterLevel: 0.05), "04-low-water", landscape)
        try await shot(MountainView(mountain: empty), "05-empty", landscape)
        try await shot(MountainView(mountain: sample), "06-dark", landscape, dark: true)
        try await shot(MountainView(mountain: sample), "07-large", portrait, size: .accessibility2)
        try await shot(MountainView(mountain: sample), "08-narrow", CGSize(width: 375, height: 1000))
    }

    private func shot(_ view: some View, _ name: String, _ size: CGSize, dark: Bool = false, size type: DynamicTypeSize = .large) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = UIHostingController(rootView: view.dynamicTypeSize(type))
        window.makeKeyAndVisible()
        window.frame = CGRect(origin: .zero, size: size)
        try await Task.sleep(for: .seconds(1))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: URL(fileURLWithPath: "/tmp/shots/\(name).png"))
    }
}
