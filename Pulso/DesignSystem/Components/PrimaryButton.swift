import SwiftUI

struct PrimaryButton: View {
    enum Variant {
        case primary
        case secondary
        /// Escuro, para uso sobre um fundo na cor primária.
        case onPrimary
    }

    @Environment(\.isEnabled) private var isEnabled

    let title: LocalizedStringKey
    var variant: Variant = .primary
    var systemImage: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.sm) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .multilineTextAlignment(.center)
            }
            .font(Theme.Typography.label)
            .foregroundStyle(foreground)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
        }
        .buttonStyle(PressableButtonStyle())
    }

    private var foreground: Color {
        guard isEnabled else { return Theme.Colors.textFaint }
        return switch variant {
        case .primary: Theme.Colors.onPrimary
        case .secondary: Theme.Colors.text
        case .onPrimary: Theme.Colors.textOnDark
        }
    }

    private var background: Color {
        guard isEnabled else { return Theme.Colors.surface }
        return switch variant {
        case .primary: Theme.Colors.primary
        case .secondary: Theme.Colors.surfaceElevated
        case .onPrimary: Theme.Colors.onPrimary
        }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        PrimaryButton(title: "Começar", action: {})
        PrimaryButton(title: "Voltar", variant: .secondary, action: {})
        PrimaryButton(title: "Continuar", action: {})
            .disabled(true)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
