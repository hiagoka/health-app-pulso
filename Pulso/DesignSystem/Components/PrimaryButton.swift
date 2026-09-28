import SwiftUI

struct PrimaryButton: View {
    enum Variant {
        case primary
        case secondary
    }

    @Environment(\.isEnabled) private var isEnabled

    let title: LocalizedStringKey
    var variant: Variant = .primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typography.label)
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
        }
        .buttonStyle(.plain)
    }

    private var foreground: Color {
        guard isEnabled else { return Theme.Colors.textFaint }
        return variant == .primary ? Theme.Colors.onPrimary : Theme.Colors.text
    }

    private var background: Color {
        guard isEnabled else { return Theme.Colors.surface }
        return variant == .primary ? Theme.Colors.primary : Theme.Colors.surfaceElevated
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
