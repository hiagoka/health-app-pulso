import Foundation

/// Implementação em memória, para Previews e testes de Feature.
@MainActor
final class MockPlanRepository: PlanRepository {
    private(set) var stored: Plano?
    var generateResult: (any Error)?
    var adjustError: (any Error)?
    /// `nil` devolve o plano recebido, com `aplicado: true`.
    var adjustResultado: AjustePlanoResultado?
    var substituirError: (any Error)?
    /// `nil` usa um exercício de exemplo no lugar do original.
    var exercicioSubstituto: Exercicio?
    private(set) var lastSubstituir: (exercicioId: String, equipamento: [Equipamento], motivo: String?)?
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

    func substituir(
        exercicioId: String, equipamento: [Equipamento], motivo: String?
    ) async throws -> TrocaExercicioResultado {
        lastSubstituir = (exercicioId, equipamento, motivo)
        if let substituirError { throw substituirError }
        let novo = exercicioSubstituto ?? Exercicio(
            id: UUID().uuidString, ordem: 1, nome: "Supino inclinado", series: 3, repsAlvo: "10-12",
            cargaAlvoKg: 14, descansoSegundos: 75, observacoes: nil
        )
        guard let atual = stored, let atualizado = atual.substituindo(exercicioId: exercicioId, por: novo)
        else { throw TrocaExercicioErro.exercicioNaoEncontrado }
        stored = atualizado
        let colocado = atualizado.treinos.flatMap(\.exercicios).first { $0.id == novo.id } ?? novo
        return TrocaExercicioResultado(plano: atualizado, exercicio: colocado)
    }
}
