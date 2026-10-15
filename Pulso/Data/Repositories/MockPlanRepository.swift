/// Implementação em memória, para Previews e testes de Feature.
@MainActor
final class MockPlanRepository: PlanRepository {
    private(set) var stored: Plano?
    var generateResult: (any Error)?
    var adjustError: (any Error)?
    /// `nil` devolve o plano recebido, com `aplicado: true`.
    var adjustResultado: AjustePlanoResultado?
    private(set) var adjustCallCount = 0
    private(set) var lastAdjust: (resumo: ResumoSemana, feedback: String?)?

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

    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado {
        adjustCallCount += 1
        lastAdjust = (resumo, feedback)
        if let adjustError { throw adjustError }
        let resultado = adjustResultado ?? AjustePlanoResultado(plano: plano, aplicado: true)
        if resultado.aplicado { stored = resultado.plano }
        return resultado
    }
}
