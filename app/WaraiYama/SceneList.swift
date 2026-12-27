import AVFoundation
import SwiftUI

/// 動画から、場面ごとの絵を取り出す。
@MainActor
final class SceneStills {
    private let generator: AVAssetImageGenerator
    private var images: [Double: CGImage] = [:]

    init(url: URL) {
        generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 640, height: 640)
        // 近くの絵で足りるので、ぴったりを待たない。
        generator.requestedTimeToleranceBefore = CMTime(seconds: 0.5, preferredTimescale: 600)
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.5, preferredTimescale: 600)
    }

    func image(at time: Double) async -> CGImage? {
        if let image = images[time] { return image }
        let image = try? await generator.image(at: CMTime(seconds: time, preferredTimescale: 600)).image
        images[time] = image
        return image
    }
}

/// 残す場面の一覧。
struct SceneList: View {
    let mountain: LaughMountain
    let scenes: [LaughMountain.Scene]
    let stills: SceneStills?

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12, alignment: .top)], spacing: 12) {
            ForEach(scenes, id: \.peak.time) { scene in
                VStack(alignment: .leading, spacing: 0) {
                    if let stills {
                        SceneStill(stills: stills, time: scene.peak.time)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(scene.start.clockText) から \(Int(scene.length.rounded()))秒")
                            .font(.system(.headline, design: .rounded).monospacedDigit())
                        Text(mountain.laughedText(for: scene))
                            .font(.system(.body, design: .rounded))
                    }
                    .padding(16)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.card, in: .rect(cornerRadius: 14))
                .clipShape(.rect(cornerRadius: 14))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct SceneStill: View {
    let stills: SceneStills
    let time: Double

    @State private var image: CGImage?

    var body: some View {
        Color.black.opacity(0.12)
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .accessibilityHidden(true)
            .task(id: time) { image = await stills.image(at: time) }
    }
}
