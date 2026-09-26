import SwiftUI

/// Título, subtítulo e a lista de opções de uma etapa.
struct OnboardingStepLayout<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(title)
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.text)
            Text(subtitle)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
                .padding(.bottom, Theme.Spacing.md)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
