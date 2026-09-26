import SwiftUI

struct OnboardingWizardView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            StepProgress(
                total: OnboardingStep.allCases.count,
                current: viewModel.currentStep.index
            )

            ScrollView {
                stepContent
            }
            .scrollBounceBehavior(.basedOnSize)

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: Theme.Spacing.md) {
                if viewModel.canGoBack {
                    PrimaryButton(title: "Voltar", variant: .secondary) {
                        viewModel.back()
                    }
                }
                PrimaryButton(title: "Continuar") {
                    viewModel.advance()
                }
                .disabled(!viewModel.canContinue)
            }
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.currentStep {
        case .objetivo:
            StepObjetivoView(selected: viewModel.draft.objetivo, onSelect: viewModel.selectObjetivo)
        case .nivel:
            StepNivelView(selected: viewModel.draft.nivel, onSelect: viewModel.selectNivel)
        case .diasDisponiveis:
            StepDiasView(selected: viewModel.draft.diasDisponiveis, onSelect: viewModel.selectDias)
        case .equipamento:
            StepEquipamentoView(
                selected: viewModel.draft.equipamento,
                onToggle: viewModel.toggleEquipamento
            )
        }
    }
}

#Preview {
    OnboardingWizardView(viewModel: OnboardingViewModel(repository: MockOnboardingRepository()))
}
