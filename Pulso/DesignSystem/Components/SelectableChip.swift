import SwiftUI

/// Linha de escolha, usada tanto para seleção única quanto múltipla.
/// Selecionada vira um bloco cheio na cor primária; um ícone opcional e um
/// subtítulo opcional dão mais contexto (usados no passo de objetivo).
struct SelectableChip: View {
    let title: String
    var subtitle: String?
    var systemImage: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .frame(width: 48, height: 48)
                        .background(iconBackground, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                        .foregroundStyle(iconForeground)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(Theme.Typography.body)
                        .foregroundStyle(foreground)
                    if let subtitle {
                        Text(subtitle)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(subtitleForeground)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                ZStack {
                    Circle()
                        .strokeBorder(ringColor, lineWidth: 2)
                        .background(Circle().fill(isSelected ? Theme.Colors.onPrimary : .clear))
                        .frame(width: 26, height: 26)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Theme.Colors.primary)
                    }
                }
            }
            .padding(.vertical, Theme.Spacing.sm + Theme.Spacing.xs)
            .padding(.horizontal, Theme.Spacing.md)
            .frame(minHeight: 72)
            .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        isSelected ? Theme.Colors.primary : Theme.Colors.surface
    }

    private var foreground: Color {
        isSelected ? Theme.Colors.onPrimary : Theme.Colors.text
    }

    private var subtitleForeground: Color {
        isSelected ? Theme.Colors.onPrimary.opacity(0.72) : Theme.Colors.textMuted
    }

    private var iconBackground: Color {
        isSelected ? Theme.Colors.onPrimary.opacity(0.14) : Theme.Colors.surfaceElevated
    }

    private var iconForeground: Color {
        isSelected ? Theme.Colors.onPrimary : Theme.Colors.primaryText
    }

    private var ringColor: Color {
        isSelected ? Theme.Colors.onPrimary : Theme.Colors.textFaint
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.sm) {
        SelectableChip(
            title: "Ganho de massa",
            subtitle: "Hipertrofia e mais volume muscular",
            systemImage: "dumbbell.fill",
            isSelected: true,
            action: {}
        )
        SelectableChip(
            title: "Perda de peso",
            subtitle: "Queimar gordura mantendo músculo",
            systemImage: "flame.fill",
            isSelected: false,
            action: {}
        )
        SelectableChip(title: "Halteres", isSelected: true, action: {})
        SelectableChip(title: "Barra e anilhas", isSelected: false, action: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
