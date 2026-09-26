import SwiftUI
import UIKit

/// Tokens visuais do Pulso. Todo componente usa estes valores, sem números
/// ou cores soltos. Paleta escura portada do app antigo, com variante clara.
enum Theme {
    enum Colors {
        static let background = Color(light: 0xF5F5F7, dark: 0x0B0B0F)
        static let surface = Color(light: 0xFFFFFF, dark: 0x17171D)
        static let surfaceSelected = Color(light: 0xDCE6FF, dark: 0x22304F)
        static let primary = Color(light: 0x3B6FF0, dark: 0x5B8CFF)
        static let primaryText = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
        static let text = Color(light: 0x16161A, dark: 0xF5F5F7)
        static let textMuted = Color(light: 0x6B6B76, dark: 0x9A9AA5)
        static let border = Color(light: 0xD9D9E0, dark: 0x2A2A33)
        static let borderSelected = Color(light: 0x3B6FF0, dark: 0x5B8CFF)
        static let danger = Color(light: 0xD93636, dark: 0xFF6B6B)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 20
        static let pill: CGFloat = 999
    }

    /// Estilos de texto do sistema, para respeitar Dynamic Type.
    enum Typography {
        static let title = Font.system(.title, weight: .bold)
        static let subtitle = Font.system(.callout, weight: .regular)
        static let label = Font.system(.subheadline, weight: .semibold)
        static let body = Font.system(.body, weight: .regular)
        static let caption = Font.system(.footnote, weight: .regular)
    }
}

extension Color {
    /// Cor que se adapta ao modo claro e escuro, a partir de valores hexadecimais.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
