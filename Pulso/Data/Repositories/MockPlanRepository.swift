/// Implementação em memória, para Previews e testes de Feature.
@MainActor
final class MockPlanRepository: PlanRepository {
    private(set) var stored: Plano?
    var generateResult: (any Error)?

    init(stored: Plano? = nil) {
        self.stored = stored
    }

    func load() async throws -> Plano? {
        stored
    }

    func generate(from onboarding: OnboardingData) async throws -> Plano {
        if let generateResult { throw generateResult }
        guard let stored else { throw PlanoErro.desconhecido }
        return stored
    }
}
