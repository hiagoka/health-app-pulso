import SwiftUI

/// Os exercícios do próximo treino em uma linha, que abre a lista completa.
struct WorkoutPreviewRow: View {
    let exercicios: [Exercicio]

    @State private var expandido = false

    private var nomes: String {
        exercicios.sorted { $0.ordem < $1.ordem }.map(\.nome).formatted(.list(type: .and))
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Button {
                withAnimation(.snappy) { expandido.toggle() }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("O que vem no treino")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.text)
                        if !expandido {
                            Text(nomes)
                                .font(Theme.Typography.subheadline)
                                .foregroundStyle(Theme.Colors.textMuted)
                                .lineLimit(2)
                        }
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

            if expandido { PlanExerciseList(exercicios: exercicios) }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }
}

#Preview {
    WorkoutPreviewRow(exercicios: Plano.exemplo.treinos[0].exercicios)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
