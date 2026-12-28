import SwiftUI

struct RootView: View {
    @Environment(AppContainer.self) private var container
    @State private var status: Status = .loading

    private enum Status {
        case loading
        case needsOnboarding
        case generatingPlan(OnboardingData)
        case planReady(Plano)
    }

    var body: some View {
        Group {
            switch status {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.Colors.background)
            case .needsOnboarding:
                OnboardingFlowView(repository: container.onboardingRepository) { onboarding in
                    status = .generatingPlan(onboarding)
                }
            case .generatingPlan(let onboarding):
                PlanGenerationView(
                    onboarding: onboarding,
                    repository: container.planRepository,
                    workoutRepository: container.workoutSessionRepository,
                    entitlementService: container.entitlementService
                )
            case .planReady(let plano):
                MainTabView(
                    plano: plano,
                    planRepository: container.planRepository,
                    workoutRepository: container.workoutSessionRepository,
                    entitlementService: container.entitlementService
                )
            }
        }
        .task {
            container.syncService.start()
            await loadStatus()
        }
        .task {
            // Adianta o login anônimo. Se falhar (sem internet), a próxima
            // chamada ao servidor tenta de novo.
            _ = try? await container.identityService.accessToken()
        }
    }

    /// A fonte da verdade é sempre o SwiftData local: um plano em cache pula
    /// direto para a semana 1, sem tela de loading nem nova chamada de rede.
    private func loadStatus() async {
        guard let onboarding = try? await container.onboardingRepository.load() else {
            status = .needsOnboarding
            return
        }
        if let plano = try? await container.planRepository.load() {
            status = .planReady(plano)
        } else {
            status = .generatingPlan(onboarding)
        }
    }
}

#Preview("Sem onboarding") {
    RootView()
        .environment(AppContainer.preview())
}

#Preview("Plano pronto") {
    RootView()
        .environment(AppContainer.preview(
            onboarding: OnboardingData(objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.nenhum]),
            plano: .exemplo
        ))
}
