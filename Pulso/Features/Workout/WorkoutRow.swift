import SwiftUI

/// Linha compacta do treino: um número, um visto ou um troféu, o título com um detalhe
/// embaixo e um valor à direita (embaixo de tudo, com letra muito grande).
struct WorkoutRow: View {
    enum Marca: Equatable {
        case numero(Int)
        case feito
        /// Feito, com a maior carga até hoje.
        case recorde
    }

    let marca: Marca
    let titulo: String
    var detalhe: String?
    var valor: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.md))

        HStack(spacing: Theme.Spacing.md) {
            marcaView
                .frame(minWidth: 16, alignment: .leading)
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                    if let detalhe {
                        Text(detalhe)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let valor {
                    Text(valor)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(marca == .recorde ? Theme.Colors.energy : Theme.Colors.textMuted)
                }
            }
        }
        .padding(.vertical, Theme.Spacing.sm + Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var marcaView: some View {
        switch marca {
        case .numero(let numero):
            Text("\(numero)")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textMuted)
                .accessibilityHidden(true)
        case .feito:
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Theme.Colors.success)
                .accessibilityLabel("Feito")
        case .recorde:
            Image(systemName: "trophy.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.Colors.energy)
                .accessibilityLabel("Recorde")
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        WorkoutRow(marca: .feito, titulo: "Supino reto", detalhe: "4 séries", valor: "40 a 42,5 kg")
        WorkoutRow(marca: .recorde, titulo: "Crucifixo", detalhe: "3 séries", valor: "16 kg")
        WorkoutRow(marca: .numero(2), titulo: "Tríceps corda", detalhe: "3 × 10-12", valor: "15 kg")
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
