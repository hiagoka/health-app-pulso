import SwiftUI

/// O plano novo antes de valer: os dias com os exercícios, e a escolha de
/// usar ou ficar com o atual.
struct NewPlanProposalView: View {
    let novo: Plano
    let temPausados: Bool
    /// A pessoa contou uma dor ou lesão no perfil.
    var temDor = false
    let erro: String?
    let onUsar: () -> Void
    let onRecusar: () -> Void

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Seu plano novo")
                            .font(Theme.Typography.largeTitle)
                            .foregroundStyle(Theme.Colors.text)
                            .accessibilityAddTraits(.isHeader)
                        Text("\(novo.objetivo.displayName), \(OnboardingDraft.diasDisplayName(novo.treinos.count)) por semana.")
                            .font(Theme.Typography.subtitle)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                    if let avisoDeDor { aviso(avisoDeDor) }
                    ForEach(novo.treinos.sorted { $0.diaIndex < $1.diaIndex }) { treino in
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            Text(treino.foco)
                                .font(Theme.Typography.title3)
                                .foregroundStyle(Theme.Colors.text)
                            PlanExerciseList(exercicios: treino.exercicios)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Theme.Spacing.md)
                        .cardBackground()
                    }
                }
                // Margem dentro da rolagem, para a sombra dos cartões caber.
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.lg)
            }
            .padding(.horizontal, -Theme.Spacing.lg)
            .scrollIndicators(.hidden)

            if let erro {
                Text(erro)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(spacing: Theme.Spacing.sm) {
                PrimaryButton(title: "Usar este plano", action: onUsar)
                PrimaryButton(title: "Ficar com o atual", variant: .secondary, action: onRecusar)
            }
        }
        .padding(Theme.Spacing.lg)
    }

    private var avisoDeDor: String? {
        if temDor {
            return String(localized: "A IA evitou o que força o lugar que você contou, mas pode errar. Confira antes de usar.")
        }
        return temPausados
            ? String(localized: "Você tem exercícios em pausa por dor. Se ela continua, conte em Dor ou lesão no perfil antes de usar este plano.")
            : nil
    }

    private func aviso(_ texto: String) -> some View {
        Text(texto)
            .font(Theme.Typography.subheadline)
            .foregroundStyle(Theme.Colors.energy)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.energySoft, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
    }
}

#Preview {
    NewPlanProposalView(novo: .exemplo, temPausados: true, erro: nil, onUsar: {}, onRecusar: {})
        .background(Theme.Colors.background)
}
