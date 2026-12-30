import SwiftUI

/// Um dia sem treino por fazer: descanso, o que passou, ou o que já foi feito.
struct DayMessageCard: View {
    let quando: String
    let titulo: String
    let texto: String
    var feito = false
    let botao: String
    let onBotao: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack(spacing: Theme.Spacing.xs) {
                    if feito {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .heavy))
                            .accessibilityLabel("Feito")
                    }
                    Text(quando)
                        .font(Theme.Typography.caption)
                        .tracking(Theme.Typography.captionTracking)
                }
                .foregroundStyle(feito ? Theme.Colors.success : Theme.Colors.textMuted)
                Text(titulo)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.text)
                Text(texto)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .fixedSize(horizontal: false, vertical: true)
            PrimaryButton(title: "\(botao)", variant: .secondary, action: onBotao)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .cardBackground()
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        DayMessageCard(
            quando: "SEXTA", titulo: "Descanso", texto: "Nenhum treino marcado para este dia.",
            botao: "Treinar toda sexta", onBotao: {}
        )
        DayMessageCard(
            quando: "FEITO · TERÇA", titulo: "Peito e tríceps", texto: "5 exercícios, ~45 min", feito: true,
            botao: "Treinar de novo", onBotao: {}
        )
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
