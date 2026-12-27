import SwiftUI

/// 画面でいちばん押してほしいボタン。
struct MainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.title3, design: .rounded).bold())
            .foregroundStyle(Color.ground)
            .padding(.horizontal, 28)
            .frame(minHeight: 60)
            .background(Color.ink.opacity(configuration.isPressed ? 0.7 : 1), in: .capsule)
            .contentShape(.capsule)
    }
}

/// そのほかのボタン。
struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded).bold())
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 20)
            .frame(minHeight: 48)
            .background(Color.card.opacity(configuration.isPressed ? 0.6 : 1), in: .capsule)
            .contentShape(.capsule)
    }
}
