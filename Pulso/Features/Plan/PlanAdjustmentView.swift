import SwiftUI

/// Sheet do ajuste semanal: o usuário pode deixar um feedback e a IA refina
/// o plano a partir dos treinos da semana. Só é aberta por quem é premium
/// (o gating fica no botão que a abre, em `PlanFlowView`).
struct PlanAdjustmentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PlanAdjustmentViewModel
    private let plano: Plano
    private let onAjustado: (Plano) -> Void

    init(
        plano: Plano,
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        onAjustado: @escaping (Plano) -> Void
    ) {
        _viewModel = State(
            initialValue: PlanAdjustmentViewModel(planRepository: planRepository, workoutRepository: workoutRepository)
        )
        self.plano = plano
        self.onAjustado = onAjustado
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Ajustar plano")
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.text)
                Text("A IA olha os treinos que você fez e refina cargas e volume. Conte como foi a semana para ajudar.")
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }

            feedbackEditor

            statusMessage

            Spacer(minLength: 0)

            if viewModel.estaAjustando {
                HStack(spacing: Theme.Spacing.sm) {
                    ProgressView()
                        .tint(Theme.Colors.ai)
                    Text("Ajustando seu plano…")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                .frame(maxWidth: .infinity)
            }

            PrimaryButton(title: "Ajustar plano") {
                Task { await viewModel.ajustar(plano: plano) }
            }
            .disabled(viewModel.estaAjustando)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
        .onChange(of: viewModel.estado) { _, estado in
            if case .aplicado(let ajustado) = estado {
                onAjustado(ajustado)
                dismiss()
            }
        }
    }

    private var feedbackEditor: some View {
        VStack(alignment: .trailing, spacing: Theme.Spacing.xs) {
            TextEditor(text: $viewModel.feedback)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.text)
                .scrollContentBackground(.hidden)
                .padding(Theme.Spacing.sm)
                .frame(height: 140)
                .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
                .overlay(alignment: .topLeading) {
                    if viewModel.feedback.isEmpty {
                        Text("Ex.: o treino de pernas ficou pesado demais")
                            .font(Theme.Typography.subtitle)
                            .foregroundStyle(Theme.Colors.textFaint)
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.md)
                            .allowsHitTesting(false)
                    }
                }
                .disabled(viewModel.estaAjustando)
                .accessibilityLabel("Feedback sobre a semana")
                .onChange(of: viewModel.feedback) { _, texto in
                    if texto.count > PlanAdjustmentViewModel.limiteFeedback {
                        viewModel.feedback = String(texto.prefix(PlanAdjustmentViewModel.limiteFeedback))
                    }
                }
            Text("\(viewModel.caracteresRestantes) caracteres restantes")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textFaint)
        }
    }

    @ViewBuilder
    private var statusMessage: some View {
        switch viewModel.estado {
        case .erro(let mensagem):
            Text(mensagem)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.danger)
        case .semMudanca:
            Text("Não conseguimos ajustar agora, então seu plano continua o mesmo. Tente de novo em instantes.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
        case .ocioso, .ajustando, .aplicado:
            EmptyView()
        }
    }
}

#Preview("Ocioso") {
    PlanAdjustmentView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        onAjustado: { _ in }
    )
}

#Preview("Erro") {
    let repository = MockPlanRepository(stored: .exemplo)
    repository.adjustError = AjusteErro.semConexao
    return PlanAdjustmentView(
        plano: .exemplo,
        planRepository: repository,
        workoutRepository: MockWorkoutSessionRepository(),
        onAjustado: { _ in }
    )
}
