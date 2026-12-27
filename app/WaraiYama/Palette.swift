import SwiftUI

extension Color {
    /// 笑いの山の赤。
    static let mountain = Color(red: 0.886, green: 0.286, blue: 0.169)
    static let water = Color(red: 0.086, green: 0.451, blue: 0.769)
    /// 画面の地。
    static let ground = adaptive(light: (1, 0.973, 0.957), dark: (0.204, 0.078, 0.051))
    /// 地の上の面。
    static let card = adaptive(light: (1, 0.890, 0.827), dark: (0.290, 0.129, 0.090))
    /// 山の図で、残す所の明るい帯。
    static let kept = adaptive(light: (1, 0.973, 0.957), dark: (0.451, 0.224, 0.161))
    static let ink = adaptive(light: (0.192, 0.063, 0.039), dark: (1, 0.914, 0.878))

    private typealias RGB = (red: Double, green: Double, blue: Double)

    private static func adaptive(light: RGB, dark: RGB) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        })
    }
}
