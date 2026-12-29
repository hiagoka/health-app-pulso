import SwiftUI

struct OnboardingWizardView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            VStack(spacing: Theme.Spacing.sm) {
                HStack {
                    Text("PASSO \(viewModel.currentStep.index + 1) DE \(OnboardingStep.allCases.count)")
                        .foregroundStyle(Theme.Colors.primaryText)
                    Spacer()
                    Text(viewModel.currentStep.kicker)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)

                StepProgress(
                    total: OnboardingStep.allCases.count,
                    current: viewModel.currentStep.index
                )
            }

            ScrollView {
                stepContent
                // Margem dentro da rolagem, para a sombra dos cartões caber.
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.bottom, Theme.Spacing.lg)
            }
            .padding(.horizontal, -Theme.Spacing.lg)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(Theme.Typography.subheadline)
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
        case .peso:
            StepPesoView(pesoKg: viewModel.draft.pesoKg, onChange: viewModel.informarPeso)
        case .dor:
            StepDorView(dor: viewModel.draft.dor, onChange: viewModel.informarDor)
        }
    }
}

#Preview {
    OnboardingWizardView(viewModel: OnboardingViewModel(repository: MockOnboardingRepository()))
}
