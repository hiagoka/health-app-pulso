import SwiftUI

/// Sheet do "Trocar treino": os treinos que ainda faltam na semana. Tocar em um
/// faz dele o próximo, sem começar.
struct WorkoutChoiceView: View {
    let atual: Treino
    let opcoes: [Treino]
    let repetidos: [Int: MusculosRepetidos]
    let onEscolher: (Treino) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Trocar treino")
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(atual.foco) continua na lista para outro dia.")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(opcoes) { treino in
                        Button {
                            onEscolher(treino)
                            dismiss()
                        } label: {
                            linha(treino)
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.Colors.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func linha(_ treino: Treino) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(treino.foco)
                .font(Theme.Typography.label)
                .foregroundStyle(Theme.Colors.text)
            Text(treino.resumoDisplay)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
            if let repete = repetidos[treino.diaIndex] {
                Text(repete.avisoDisplay)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.energy)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .cardBackground(radius: Theme.Radius.lg)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WorkoutChoiceView(
        atual: Plano.exemplo.treinos[1],
        opcoes: [Plano.exemplo.treinos[0], Plano.exemplo.treinos[2]],
        repetidos: [1: MusculosRepetidos(musculos: [.ombros, .triceps], hoje: false)],
        onEscolher: { _ in }
    )
}
