import SwiftUI

/// 四隅の、家族ごとのたたく所。
struct CornerPads: View {
    let members: [FamilyMember]
    let onLaugh: (FamilyMember.ID) -> Void

    var body: some View {
        GeometryReader { proxy in
            let radius = min(max(min(proxy.size.width, proxy.size.height) * 0.24, 120), 210)
            ForEach(members) { member in
                let corner = Corner.of(member.id)
                CornerPad(member: member, corner: corner, radius: radius) { onLaugh(member.id) }
                    .position(
                        x: corner.isLeading ? radius / 2 : proxy.size.width - radius / 2,
                        y: corner.isTop ? radius / 2 : proxy.size.height - radius / 2
                    )
            }
        }
    }
}

private struct CornerPad: View {
    let member: FamilyMember
    let corner: Corner
    let radius: Double
    let onLaugh: () -> Void

    @State private var laughs: [UUID] = []

    private var alignment: Alignment {
        switch corner {
        case .bottomLeading: .bottomLeading
        case .bottomTrailing: .bottomTrailing
        case .topLeading: .topLeading
        case .topTrailing: .topTrailing
        }
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: corner == .bottomTrailing ? radius : 0,
            bottomLeadingRadius: corner == .topTrailing ? radius : 0,
            bottomTrailingRadius: corner == .topLeading ? radius : 0,
            topTrailingRadius: corner == .bottomLeading ? radius : 0
        )
    }

    var body: some View {
        shape
            .fill(Color.member(member.id).opacity(laughs.isEmpty ? 0.8 : 1))
            .overlay {
                shape.fill(.white.opacity(laughs.isEmpty ? 0 : 0.25))
            }
            .overlay(alignment: alignment) {
                Text(member.name)
                    .font(.system(size: radius * 0.14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: radius * 0.62, alignment: corner.isLeading ? .leading : .trailing)
                    .padding(radius * 0.15)
            }
            .overlay {
                ForEach(laughs, id: \.self) { id in
                    LaughMark(color: .member(member.id), size: radius * 0.24, rises: !corner.isTop) {
                        laughs.removeAll { $0 == id }
                    }
                }
            }
            .overlay { TouchDownArea(onTouch: laugh) }
            .frame(width: radius, height: radius)
            .accessibilityElement()
            .accessibilityLabel("\(member.name)が笑った")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { laugh() }
    }

    private func laugh() {
        laughs.append(UUID())
        onLaugh()
    }
}

/// たたいたときに浮かぶ「ハハ」。
private struct LaughMark: View {
    let color: Color
    let size: Double
    let rises: Bool
    let onEnd: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGone = false

    var body: some View {
        Text("ハハ")
            .font(.system(size: size, weight: .black, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, size * 0.4)
            .padding(.vertical, size * 0.1)
            .background(.white, in: .capsule)
            .fixedSize()
            .offset(y: reduceMotion ? 0 : (isGone ? size * 3 : size * 0.5) * (rises ? -1 : 1))
            .opacity(isGone ? 0 : 1)
            .task {
                withAnimation(.easeOut(duration: 0.9)) { isGone = true }
                try? await Task.sleep(for: .seconds(0.9))
                onEnd()
            }
    }
}

/// 指が触れた瞬間に知らせる面。離すまで待たず、4人が同時に触れても1人ずつ届く。
private struct TouchDownArea: UIViewRepresentable {
    let onTouch: () -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.onTouch = onTouch
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) {
        view.onTouch = onTouch
    }

    final class TouchView: UIView {
        var onTouch: () -> Void = {}

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            onTouch()
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        Color.black
        CornerPads(members: Family().members) { _ in }
    }
    .ignoresSafeArea()
}
#endif
