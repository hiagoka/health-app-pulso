import SwiftUI

/// Título de seção e linhas separadas por divisores.
struct WorkoutSection<Item: Identifiable, Row: View>: View {
    let titulo: LocalizedStringKey
    let itens: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titulo)
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(itens.enumerated()), id: \.element.id) { indice, item in
                if indice > 0 {
                    Rectangle()
                        .fill(Theme.Colors.border)
                        .frame(height: 1)
                }
                row(item)
            }
        }
    }
}

#Preview {
    WorkoutSection(titulo: "EXERCÍCIOS", itens: Treino.exemplo.exercicios) { exercicio in
        WorkoutRow(
            marca: exercicio.ordem == 1 ? .feito : .numero(exercicio.ordem),
            titulo: exercicio.nome,
            detalhe: exercicio.alvoDisplay,
            valor: exercicio.cargaDisplay
        )
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
