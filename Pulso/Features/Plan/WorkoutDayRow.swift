import SwiftUI

/// Um dia da semana que não é o destaque: linha de uma lista, que abre para
/// mostrar os exercícios e o botão de começar. O fundo é de quem a agrupa.
struct WorkoutDayRow: View {
    let treino: Treino
    /// O número ou o dia da semana, no quadrado à esquerda.
    let selo: String
    /// Como `selo`, por extenso, para o VoiceOver.
    let quando: String
    /// Troca o resumo dos exercícios, se houver algo a dizer sobre o dia.
    var situacao: String?
    let concluido: Bool
    let onComecar: () -> Void

    @State private var expandido = false

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Button {
                withAnimation(.snappy) { expandido.toggle() }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    quadrado
                    VStack(alignment: .leading, spacing: 2) {
                        Text(treino.foco)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.text)
                            .multilineTextAlignment(.leading)
                        Text(detalhe)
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
            .accessibilityLabel("\(quando), \(treino.foco)")
            .accessibilityValue(detalhe)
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
    }

    private var detalhe: String { situacao ?? (concluido ? String(localized: "Feito nesta semana") : treino.resumoDisplay) }

    private var quadrado: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.sm)
                .fill(concluido ? Theme.Colors.successSoft : Theme.Colors.surfaceElevated)
            if concluido {
                Image(systemName: "checkmark")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Theme.Colors.success)
            } else {
                Text(selo)
                    .font(selo.count > 1 ? Theme.Typography.label : Theme.Typography.title3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(Theme.Colors.text)
            }
        }
        .frame(width: 48, height: 48)
    }
}

#Preview {
    VStack(spacing: 0) {
        WorkoutDayRow(treino: Plano.exemplo.treinos[1], selo: "2", quando: "Dia 2", concluido: false, onComecar: {})
        WorkoutDayRow(treino: Plano.exemplo.treinos[2], selo: "Ter", quando: "Terça", concluido: true, onComecar: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
