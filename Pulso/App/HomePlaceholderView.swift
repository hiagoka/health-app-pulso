import SwiftUI

/// Tela provisória exibida depois do onboarding, até a geração do plano existir.
struct HomePlaceholderView: View {
    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text("Tudo pronto!")
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.text)
            Text("Seu plano será gerado aqui.")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
    }
}

#Preview {
    HomePlaceholderView()
}
