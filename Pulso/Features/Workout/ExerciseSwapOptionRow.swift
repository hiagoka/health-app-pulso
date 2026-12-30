import SwiftUI

/// Uma opção de troca: nome, o alvo embaixo e a carga à direita.
struct ExerciseSwapOptionRow: View {
    let opcao: AlternativaTroca

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(opcao.exercicio.nome)
                    .font(Theme.Typography.label)
                    .foregroundStyle(Theme.Colors.text)
                Text(opcao.exercicio.alvoDisplay)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                if let musculo = opcao.outroMusculo {
                    Text("Treina outro músculo: \(musculo.displayName)")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.energy)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(opcao.exercicio.cargaDisplay)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(opcao.exercicio.cargaAlvoKg > 0 ? Theme.Colors.text : Theme.Colors.textMuted)
        }
        .padding(Theme.Spacing.md)
        .cardBackground(radius: Theme.Radius.lg)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let exercicio = Plano.exemplo.treinos[0].exercicios[0]
    VStack {
        ExerciseSwapOptionRow(opcao: AlternativaTroca(exercicio: exercicio))
        ExerciseSwapOptionRow(opcao: AlternativaTroca(exercicio: exercicio, outroMusculo: .gluteos))
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
