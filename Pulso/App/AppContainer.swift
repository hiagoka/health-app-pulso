import Functions
import Observation
import SwiftData

/// Raiz de injeção de dependências. Repositories e Services são criados aqui
/// e entregues às Features via `Environment` ou `init`. Único lugar do app
/// onde a criação de dependências concretas é permitida.
@MainActor
@Observable
final class AppContainer {
    let onboardingRepository: any OnboardingRepository
    let planRepository: any PlanRepository

    init(onboardingRepository: any OnboardingRepository, planRepository: any PlanRepository) {
        self.onboardingRepository = onboardingRepository
        self.planRepository = planRepository
    }

    /// Container de produção, com o SwiftData salvo em disco e a Edge
    /// Function real via `supabase-swift`.
    static func live() throws -> AppContainer {
        let modelContainer = try ModelContainer(for: OnboardingRecord.self, PlanRecord.self)
        let functionsClient = FunctionsClient(
            url: SupabaseEnvironment.functionsURL,
            headers: [
                "apikey": SupabaseEnvironment.anonKey,
                "Authorization": "Bearer \(SupabaseEnvironment.anonKey)",
            ]
        )
        return AppContainer(
            onboardingRepository: SwiftDataOnboardingRepository(modelContainer: modelContainer),
            planRepository: RemotePlanRepository(
                remote: SupabaseGeneratePlanRemoteDataSource(client: functionsClient),
                modelContainer: modelContainer
            )
        )
    }

    /// Container com mocks, para Previews.
    static func preview(onboarding: OnboardingData? = nil, plano: Plano? = nil) -> AppContainer {
        AppContainer(
            onboardingRepository: MockOnboardingRepository(stored: onboarding),
            planRepository: MockPlanRepository(stored: plano)
        )
    }
}
