import SwiftUI

/// 動画の時間に沿った笑いの山と、水。水の上に出ている所が残る。
struct MountainChart: View {
    let mountain: LaughMountain
    let scenes: [LaughMountain.Scene]
    let waterLevel: Double

    /// 山の上に「のこす」を書くための空き。
    private static let headroom = 34.0

    var body: some View {
        Canvas { context, size in
            let width = Double(size.width)
            let ground = Double(size.height)
            let scaleY = max(ground - Self.headroom, 0)
            let scaleX = mountain.duration > 0 ? width / mountain.duration : 0

            for scene in scenes {
                let band = CGRect(x: scene.start * scaleX, y: 0, width: scene.length * scaleX, height: ground)
                context.fill(Path(band), with: .color(.kept))
            }

            var ridge = Path()
            ridge.move(to: CGPoint(x: 0, y: ground))
            for point in mountain.points {
                ridge.addLine(to: CGPoint(x: point.time * scaleX, y: ground - point.height * scaleY))
            }
            ridge.addLine(to: CGPoint(x: width, y: ground))
            ridge.closeSubpath()
            context.fill(ridge, with: .color(.mountain))

            context.fill(
                Self.water(width: width, bottom: ground, surface: ground - waterLevel * scaleY),
                with: .color(.water.opacity(0.72))
            )

            for laugh in mountain.laughs {
                // 同じころに笑った人の点が重ならないよう、人ごとに高さを変える。
                let row = mountain.members.firstIndex { $0.id == laugh.memberID } ?? 0
                let center = CGPoint(x: laugh.time * scaleX, y: ground - 12 - Double(row) * 12)
                let dot = CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: dot), with: .color(.white))
            }

            var labelsEnd = -Double.infinity
            for scene in scenes {
                let label = context.resolve(
                    Text("のこす")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.ink)
                )
                let center = (scene.start + scene.end) / 2 * scaleX
                let half = Double(label.measure(in: size).width) / 2
                // となりの文字と重なるか、図の端で切れるなら書かない。
                guard center - half > labelsEnd + 4, center - half >= 0, center + half <= width else { continue }
                context.draw(label, at: CGPoint(x: center, y: 16))
                labelsEnd = center + half
            }
        }
        .background(Color.card)
        .clipShape(.rect(cornerRadius: 18))
        .accessibilityElement()
        .accessibilityLabel("笑いの山")
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: String {
        guard !scenes.isEmpty else { return "残る場面はない" }
        return scenes
            .map { "\($0.start.clockText)から\(Int($0.length.rounded()))秒、\(mountain.laughedText(for: $0))" }
            .joined(separator: "。")
    }

    private static func water(width: Double, bottom: Double, surface: Double) -> Path {
        let wavelength = 40.0
        var path = Path()
        path.move(to: CGPoint(x: 0, y: bottom))
        for x in stride(from: 0.0, through: width + 4, by: 4) {
            let wave = sin(x / wavelength * 2 * Double.pi) * 2.5
            path.addLine(to: CGPoint(x: x, y: surface + wave))
        }
        path.addLine(to: CGPoint(x: width + 4, y: bottom))
        path.closeSubpath()
        return path
    }
}
