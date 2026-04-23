import DynamicColor
import SwiftUI

struct ExtraBarTheme {
    let background: Color
    let border: Color
    let separator: Color
    let textPrimary: Color
    let textSecondary: Color
    let positive: Color
    let negative: Color
}

protocol ExtraBarThemeProviding {
    func floatingBarTheme() -> ExtraBarTheme
}

struct DynamicColorExtraBarThemeService: ExtraBarThemeProviding {
    nonisolated(unsafe) private static let theme: ExtraBarTheme = {
        let base = DynamicColor(hex: 0x070707)
        let accent = DynamicColor(hex: 0x2E8BFF)

        return ExtraBarTheme(
            background: base.lighter(amount: 0.02).withAlphaComponent(0.94).swiftUIColor,
            border: DynamicColor(hex: 0xFFFFFF).withAlphaComponent(0.20).swiftUIColor,
            separator: DynamicColor(hex: 0xFFFFFF).withAlphaComponent(0.34).swiftUIColor,
            textPrimary: DynamicColor(hex: 0xFFFFFF).swiftUIColor,
            textSecondary: DynamicColor(hex: 0xB8B8B8).swiftUIColor,
            positive: accent.mixed(withColor: DynamicColor(hex: 0x27EA42), weight: 0.86).swiftUIColor,
            negative: DynamicColor(hex: 0xFF493D).swiftUIColor
        )
    }()

    func floatingBarTheme() -> ExtraBarTheme { Self.theme }
}

private extension DynamicColor {
    var swiftUIColor: Color {
        Color(nsColor: self)
    }
}
