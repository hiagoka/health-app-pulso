import SwiftUI

/// Sugere um peso para a próxima série. Ignorar é só não tocar; tocar de novo
/// desfaz.
struct LoadSuggestionCard: View {
    let sugestao: SugestaoCarga
    let aceita: Bool
    let onTocar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(WorkoutVoice.sugestao(sobe: sugestao.sobe))
                    .font(Theme.Typography.label)
                    .foregroundStyle(Theme.Colors.text)
                Text("Se não tiver esse peso, use o mais perto.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)

            PrimaryButton(
                title: aceita ? "Próxima com \(peso)" : "Usar \(peso)",
                variant: aceita ? .primary : .secondary,
                systemImage: aceita ? "checkmark" : (sugestao.sobe ? "arrow.up" : "arrow.down"),
                action: onTocar
            )
            .accessibilityHint(aceita ? "Toque para desfazer" : "")
            .accessibilityAddTraits(aceita ? .isSelected : [])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .cardBackground()
        .sensoryFeedback(.selection, trigger: aceita)
    }

    private var peso: String { "\(sugestao.cargaKg.formatted()) kg" }
}

#Preview {
    @Previewable @State var aceita = false
    let exercicio = Plano.exemplo.treinos[0].exercicios[0]
    let sugestoes = [3, 10].compactMap { rpe in
        SugestaoCarga(
            exercicio: exercicio,
            serie: RegistroSerie(
                id: "r", exercicioId: "1", numero: 1, cargaKg: 20, repeticoes: 10, rpe: rpe, completedAt: .now
            ),
            podeSubir: true
        )
    }
    VStack(spacing: Theme.Spacing.md) {
        ForEach(sugestoes, id: \.cargaKg) { sugestao in
            LoadSuggestionCard(sugestao: sugestao, aceita: aceita) { aceita.toggle() }
        }
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
