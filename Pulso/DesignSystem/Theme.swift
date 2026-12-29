import SwiftUI
import UIKit

/// Tokens visuais do Pulso. Todo componente usa estes valores, sem números
/// ou cores soltos. Paleta e tipografia portadas do protótipo do Claude
/// Design ("Pulso — Protótipo de telas"), com as mesmas famílias e pesos
/// documentados na prancha de identidade visual.
enum Theme {
    enum Colors {
        // Fundo e superfícies. No claro, o fundo tem cor para os cartões brancos
        // se destacarem dele.
        static let background = Color(light: 0xEFE4E9, dark: 0x070D20)
        static let surface = Color(light: 0xFFFFFF, dark: 0x101830)
        static let surfaceElevated = Color(light: 0xE0CFD7, dark: 0x1A2442)
        static let border = Color(light: 0xD9C8D0, dark: 0x242F50)
        static let borderStrong = Color(light: 0xC2AEB8, dark: 0x354268)
        /// Sombra dos cartões. No escuro quase não aparece: ali quem separa é a cor.
        static let shadow = Color(light: 0x5A1F38, dark: 0x000000).opacity(0.14)

        // Texto.
        static let text = Color(light: 0x17111C, dark: 0xF6F2F7)
        static let textMuted = Color(light: 0x5F5466, dark: 0xA9B4D0)
        static let textFaint = Color(light: 0xA89AA3, dark: 0x5C688C)

        // Primária ("pulso"), o vermelho rosado da marca.
        static let primary = Color(light: 0xFF2E63, dark: 0xFF2E63)
        /// Variante de texto sobre fundo neutro: mais escura no claro, para contraste.
        static let primaryText = Color(light: 0xD1104A, dark: 0xFF2E63)
        static let primaryPressed = Color(hex: 0xD1104A)
        /// Texto/ícone sobre um preenchimento primário — sempre escuro, nos dois temas.
        static let onPrimary = Color(hex: 0x0B0A12)
        /// Texto sobre um preenchimento `onPrimary` — sempre claro, nos dois temas.
        static let textOnDark = Color(hex: 0xF6F2F7)
        static let primarySoft = Color(hex: 0xFF2E63).opacity(0.14)

        // Acentos semânticos.
        /// Elétrico: tudo que é IA.
        static let ai = Color(light: 0x5B3DE0, dark: 0xA794FF)
        static let aiSoft = Color(hex: 0x7C5CFF).opacity(0.16)
        /// Energia: Pro, destaque, recordes.
        static let energy = Color(light: 0x8A5000, dark: 0xFFB020)
        static let energyFill = Color(hex: 0xFFB020)
        static let energySoft = Color(hex: 0xFFB020).opacity(0.16)
        /// Recuperação: concluído e descanso.
        static let success = Color(light: 0x08694A, dark: 0x2EE6A6)
        static let successFill = Color(hex: 0x2EE6A6)
        static let successSoft = successFill.opacity(0.16)

        static let danger = Color(light: 0xD1104A, dark: 0xFF6B6B)

        // Mantidos por compatibilidade com telas existentes.
        static let surfaceSelected = primary
        static let borderSelected = primary
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        /// Selos e controles pequenos.
        static let sm: CGFloat = 10
        /// Botões.
        static let md: CGFloat = 18
        /// Chips e linhas de escolha.
        static let lg: CGFloat = 22
        /// Cartões maiores (dia de treino, resumo).
        static let xl: CGFloat = 26
        static let pill: CGFloat = 999
    }

    /// Famílias de fonte carregadas de `Resources/Fonts`, registradas via
    /// `UIAppFonts` no Info.plist. Cada uma é uma fonte variável (eixo wght);
    /// `Font.custom(_:size:).weight(_:)` seleciona a instância nomeada mais
    /// próxima do peso pedido.
    private enum FontFamily {
        static let body = "Instrument Sans"
        static let mono = "JetBrains Mono"
    }

    /// Estilos de texto do protótipo, mapeados 1:1 para os nomes que a
    /// prancha de identidade já associa aos text styles do SwiftUI.
    /// `Font.custom` com tamanho relativo a `.body` respeita Dynamic Type.
    enum Typography {
        /// Instrument Sans 96/800. O número do pôster de fim de treino.
        static let poster = Font.custom(FontFamily.body, size: 96, relativeTo: .largeTitle)
            .weight(.heavy)
        /// Instrument Sans 19/600. Números de uma escala para tocar.
        static let scale = Font.custom(FontFamily.body, size: 19, relativeTo: .title3)
            .weight(.semibold)
        /// Instrument Sans 64/700. Contagem grande do descanso.
        static let timer = Font.custom(FontFamily.body, size: 64, relativeTo: .largeTitle)
            .weight(.bold)
        /// Instrument Sans 37/700. Título de tela de destaque (ex.: "Seu plano").
        static let largeTitle = Font.custom(FontFamily.body, size: 37, relativeTo: .largeTitle)
            .weight(.bold)
        /// Instrument Sans 32/700. Título de etapa do onboarding, confirmação.
        static let title = Font.custom(FontFamily.body, size: 32, relativeTo: .title)
            .weight(.bold)
        /// Instrument Sans 25/700. Título de card grande (ex.: nome do exercício em foco).
        static let title2 = Font.custom(FontFamily.body, size: 25, relativeTo: .title2)
            .weight(.bold)
        /// Instrument Sans 23/700. Título de card médio (ex.: foco do dia de treino).
        static let title3 = Font.custom(FontFamily.body, size: 23, relativeTo: .title3)
            .weight(.bold)
        /// Instrument Sans 17/600. Texto de peso médio (título de item de lista).
        static let body = Font.custom(FontFamily.body, size: 17, relativeTo: .body)
            .weight(.semibold)
        /// Instrument Sans 17/400. Parágrafo corrido, subtítulo de tela.
        static let subtitle = Font.custom(FontFamily.body, size: 17, relativeTo: .body)
            .weight(.regular)
        /// Instrument Sans 15/500. Texto secundário pequeno (ex.: alvo de série).
        static let subheadline = Font.custom(FontFamily.body, size: 15, relativeTo: .subheadline)
            .weight(.medium)
        /// Instrument Sans 17/700. Rótulo de botão.
        static let label = Font.custom(FontFamily.body, size: 17, relativeTo: .body)
            .weight(.bold)
        /// JetBrains Mono 12/700, para rótulos em caixa alta com tracking largo
        /// (ex.: "PASSO 1 DE 4"). Aplique `.textCase(.uppercase)` e
        /// `Theme.Typography.captionTracking` no call site.
        static let caption = Font.custom(FontFamily.mono, size: 12, relativeTo: .caption)
            .weight(.bold)
        static let captionTracking: CGFloat = 1.4
    }
}

extension Color {
    /// Cor que se adapta ao modo claro e escuro, a partir de valores hexadecimais.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// Cor fixa, igual nos dois temas.
    init(hex: UInt32) {
        self.init(light: hex, dark: hex)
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
