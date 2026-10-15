import SwiftUI

/// Tela de loading da geração do plano, seguida da semana 1 no sucesso, ou
/// do erro amigável com "Tentar de novo".
struct PlanGenerationView: View {
    @State private var viewModel: PlanGenerationViewModel
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository
    private let entitlementService: any EntitlementService

    @State private var showPaywall = false

    init(
        onboarding: OnboardingData,
        repository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        entitlementService: any EntitlementService
    ) {
        _viewModel = State(
            initialValue: PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        )
        self.planRepository = repository
        self.workoutRepository = workoutRepository
        self.entitlementService = entitlementService
    }

    var body: some View {
        content
            .task {
                await viewModel.gerar()
                // RootView só mostra esta tela quando ainda não existe plano
                // em cache, ou seja, isto é sempre a primeira geração.
                if case .sucesso = viewModel.estado, !entitlementService.isPremium {
                    showPaywall = true
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallSheetView { showPaywall = false }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.estado {
        case .carregando:
            loadingView
        case .sucesso(let plano):
            PlanFlowView(
                plano: plano,
                planRepository: planRepository,
                workoutRepository: workoutRepository,
                entitlementService: entitlementService
            )
        case .erro(let mensagem):
            errorView(mensagem)
        }
    }

    private var loadingView: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
                .tint(Theme.Colors.primary)
            Text("Montando seu plano…")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
    }

    private func errorView(_ mensagem: String) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            VStack(spacing: Theme.Spacing.sm) {
                Text("Não foi dessa vez")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.text)
                Text(mensagem)
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            PrimaryButton(title: "Tentar de novo") {
                Task { await viewModel.gerar() }
            }
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
    }
}

#Preview("Carregando") {
    PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres]),
        repository: MockPlanRepository(),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Erro") {
    let repository = MockPlanRepository()
    repository.generateResult = PlanoErro.semConexao
    return PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres]),
        repository: repository,
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}
