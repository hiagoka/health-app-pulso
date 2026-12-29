import SwiftUI

/// Bloco do perfil que abre a tela de uma resposta: o rótulo, o valor em
/// destaque e um detalhe visual embaixo.
struct ProfileTile<Detalhe: View>: View {
    let rotulo: LocalizedStringKey
    let valor: String
    let action: () -> Void
    @ViewBuilder let detalhe: Detalhe

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.Spacing.sm) {
                        Text(rotulo)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        EditIcon()
                    }
                    Text(valor)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Spacer(minLength: 0)
                detalhe
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Toque para mudar")
    }
}

/// O lápis de um bloco que abre para mudar a resposta.
private struct EditIcon: View {
    var body: some View {
        Image(systemName: "pencil")
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Theme.Colors.primaryText)
            .accessibilityHidden(true)
    }
}

/// Três barras que crescem, acesas até o nível.
struct LevelBars: View {
    let nivel: Nivel?

    private var acesas: Int { nivel.flatMap(Nivel.allCases.firstIndex).map { $0 + 1 } ?? 0 }

    var body: some View {
        HStack(alignment: .bottom, spacing: Theme.Spacing.xs) {
            ForEach(1...Nivel.allCases.count, id: \.self) { barra in
                Capsule()
                    .fill(barra <= acesas ? Theme.Colors.primary : Theme.Colors.borderStrong)
                    .frame(width: 10, height: CGFloat(barra) * 10)
            }
        }
        .frame(height: 30, alignment: .bottom)
    }
}

/// O que a pessoa tem para treinar, pelo nome, numa linha que abre a escolha.
struct ProfileEquipmentRow: View {
    let texto: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Equipamento")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                    Text(texto)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                EditIcon()
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Toque para mudar")
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.sm) {
        ProfileTile(rotulo: "Nível", valor: "Intermediário", action: {}) { LevelBars(nivel: .intermediario) }
        ProfileEquipmentRow(texto: "Halteres, Kettlebell", action: {})
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
