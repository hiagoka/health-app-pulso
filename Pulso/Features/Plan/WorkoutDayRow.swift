import SwiftUI

/// Um dia da semana que não é o destaque: linha compacta que abre para
/// mostrar os exercícios e o botão de começar.
struct WorkoutDayRow: View {
    let treino: Treino
    let concluido: Bool
    let onComecar: () -> Void

    @State private var expandido = false

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Button {
                withAnimation(.snappy) { expandido.toggle() }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    selo
                    VStack(alignment: .leading, spacing: 2) {
                        Text(treino.foco)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.text)
                            .multilineTextAlignment(.leading)
                        Text(concluido ? String(localized: "Feito nesta semana") : treino.resumoDisplay)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(concluido ? Theme.Colors.success : Theme.Colors.textMuted)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textMuted)
                        .rotationEffect(.degrees(expandido ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Dia \(treino.diaIndex), \(treino.foco)")
            .accessibilityValue(concluido ? String(localized: "Feito nesta semana") : treino.resumoDisplay)
            .accessibilityHint(expandido ? "Esconde os exercícios" : "Mostra os exercícios")

            if expandido {
                PlanExerciseList(exercicios: treino.exercicios)
                PrimaryButton(
                    title: concluido ? "Treinar de novo" : "Começar treino",
                    variant: .secondary,
                    action: onComecar
                )
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
    }

    private var selo: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.sm)
                .fill(concluido ? Theme.Colors.successSoft : Theme.Colors.surfaceElevated)
            if concluido {
                Image(systemName: "checkmark")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Theme.Colors.success)
            } else {
                Text("\(treino.diaIndex)")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.primaryText)
            }
        }
        .frame(width: 48, height: 48)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.sm) {
        WorkoutDayRow(treino: Plano.exemplo.treinos[1], concluido: false, onComecar: {})
        WorkoutDayRow(treino: Plano.exemplo.treinos[2], concluido: true, onComecar: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
