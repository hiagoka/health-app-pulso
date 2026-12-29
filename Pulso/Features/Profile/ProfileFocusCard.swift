import SwiftUI

/// Destaque do perfil: o foco do treino, com os outros a um toque.
struct ProfileFocusCard: View {
    let foco: Objetivo?
    let onEscolher: (Objetivo) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("SEU FOCO")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(foco?.displayName ?? String(localized: "Escolha um"))
                        .font(Theme.Typography.title)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(foco?.subtitle ?? " ")
                        .font(Theme.Typography.subheadline)
                }
                .id(foco)
                .transition(.opacity)
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: Theme.Spacing.sm) {
                ForEach(Objetivo.allCases, id: \.self, content: botao)
            }
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.primary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.primary)
        .animation(.snappy, value: foco)
        .sensoryFeedback(.selection, trigger: foco)
    }

    private func botao(_ objetivo: Objetivo) -> some View {
        let escolhido = foco == objetivo
        return Button { onEscolher(objetivo) } label: {
            Image(systemName: objetivo.systemImage)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(escolhido ? Theme.Colors.textOnDark : Theme.Colors.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(
                    Theme.Colors.onPrimary.opacity(escolhido ? 1 : 0.12),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.md)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(objetivo.displayName)
        .accessibilityAddTraits(escolhido ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var foco: Objetivo? = .ganhoMassa
    ProfileFocusCard(foco: foco) { foco = $0 }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
