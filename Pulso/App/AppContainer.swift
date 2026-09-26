import Observation
import SwiftData

/// Raiz de injeção de dependências. Repositories e Services são criados aqui
/// e entregues às Features via `Environment` ou `init`. Único lugar do app
/// onde a criação de dependências concretas é permitida.
@MainActor
@Observable
final class AppContainer {
    let onboardingRepository: any OnboardingRepository

    init(onboardingRepository: any OnboardingRepository) {
        self.onboardingRepository = onboardingRepository
    }

    /// Container de produção, com o SwiftData salvo em disco.
    static func live() throws -> AppContainer {
        let modelContainer = try ModelContainer(for: OnboardingRecord.self)
        return AppContainer(
            onboardingRepository: SwiftDataOnboardingRepository(modelContainer: modelContainer)
        )
    }

    /// Container com mocks, para Previews.
    static func preview(onboarding: OnboardingData? = nil) -> AppContainer {
        AppContainer(onboardingRepository: MockOnboardingRepository(stored: onboarding))
    }
}
