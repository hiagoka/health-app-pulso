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
                .padding(.vertical, Theme.Spacing.md)
                .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.md)
                        .stroke(stroke, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    private var foreground: Color {
        guard isEnabled else { return Theme.Colors.textMuted }
        return variant == .primary ? Theme.Colors.primaryText : Theme.Colors.text
    }

    private var background: Color {
        guard isEnabled else { return Theme.Colors.border }
        return variant == .primary ? Theme.Colors.primary : Theme.Colors.surface
    }

    private var stroke: Color {
        guard isEnabled else { return Theme.Colors.border }
        return variant == .primary ? Theme.Colors.primary : Theme.Colors.border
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
