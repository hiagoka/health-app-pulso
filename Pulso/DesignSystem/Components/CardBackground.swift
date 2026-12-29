import SwiftUI

extension View {
    /// Fundo de cartão, com a sombra que o solta da tela. A sombra é da forma, e
    /// não do conteúdo: uma animação dentro do cartão não a redesenha. Quem rola
    /// precisa de margem dentro do `ScrollView`, senão ela é cortada.
    func cardBackground(_ cor: Color = Theme.Colors.surface, radius: CGFloat = Theme.Radius.xl) -> some View {
        background(
            cor.shadow(.drop(color: Theme.Colors.shadow, radius: 14, y: 6)),
            in: RoundedRectangle(cornerRadius: radius)
        )
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        ForEach([Theme.Colors.surface, Theme.Colors.primary, Theme.Colors.successFill], id: \.self) { cor in
            Text("Cartão")
                .font(Theme.Typography.title3)
                .frame(maxWidth: .infinity, minHeight: 120)
                .cardBackground(cor)
        }
    }
    .padding(Theme.Spacing.lg)
    .frame(maxHeight: .infinity)
    .background(Theme.Colors.background)
}
