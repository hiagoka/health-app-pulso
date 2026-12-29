import SwiftUI

/// Exercícios em pausa por causa de uma dor: uma linha que abre a lista, com a
/// carga de cada um na volta, e o botão de voltar com eles.
struct PausedExercisesRow: View {
    let exercicios: [Exercicio]
    let falhou: Bool
    let onVoltar: () -> Void

    @State private var expandido = false

    /// Numerados de novo: a ordem original é a de cada dia.
    private var naVolta: [Exercicio] {
        exercicios.enumerated().map { indice, exercicio in
            var volta = exercicio.voltandoDaPausa()
            volta.ordem = indice + 1
            return volta
        }
    }

    private var tempoParado: [String: String] {
        Dictionary(
            exercicios.compactMap { exercicio in
                exercicio.diasParado().map { (exercicio.id, AdjustmentVoice.parado(dias: $0)) }
            },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Button {
                withAnimation(.snappy) { expandido.toggle() }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(width: 48, height: 48)
                        .foregroundStyle(Theme.Colors.energy)
                        .background(Theme.Colors.energySoft, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AdjustmentVoice.emPausa(exercicios: exercicios.count))
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.text)
                        Text("Por causa da dor")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textMuted)
                        .rotationEffect(.degrees(expandido ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityHint(expandido ? "Esconde os exercícios" : "Mostra os exercícios")

            if expandido {
                PlanExerciseList(exercicios: naVolta, detalhes: tempoParado)
                Text("Volte quando não doer mais. Quanto mais tempo parado, mais leve cada um volta, como na lista. Se a dor continuar ou piorar, procure um médico ou fisioterapeuta.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if falhou {
                    Text("Não conseguimos salvar o plano. Tente de novo.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.danger)
                }
                PrimaryButton(
                    title: exercicios.count == 1 ? "Voltar com ele" : "Voltar com eles",
                    variant: .secondary,
                    action: onVoltar
                )
            }
        }
        .padding(Theme.Spacing.md)
        .cardBackground()
    }
}

#Preview {
    let exercicios = zip(Plano.exemplo.treinos[0].exercicios, [5, 40]).map { exercicio, dias in
        var exercicio = exercicio
        exercicio.emPausa = true
        exercicio.pausadoEm = .now.addingTimeInterval(-Double(dias) * 86_400)
        return exercicio
    }
    return ScrollView {
        PausedExercisesRow(exercicios: exercicios, falhou: false, onVoltar: {})
            .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
