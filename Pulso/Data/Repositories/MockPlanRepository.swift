import Foundation

/// Implementação em memória, para Previews e testes de Feature.
@MainActor
final class MockPlanRepository: PlanRepository {
    private(set) var stored: Plano?
    var generateResult: (any Error)?
    /// Quando preenchido, `generate` o devolve como plano reserva, sem guardar.
    var planoReserva: Plano?
    /// Faz `generate` dizer que o plano é o da geração grátis já usada.
    var planoAnterior = false
    /// O que `proporNovo` devolve; `nil` lança `PlanoErro.desconhecido`.
    var planoNovo: Plano?
    private(set) var ultimoPedidoDeNovo: OnboardingData?
    var usarReservaError: (any Error)?
    var adjustError: (any Error)?
    var aplicarAjusteError: (any Error)?
    /// `nil` devolve o plano recebido, com `ajustado: true`.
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

    func generate(from onboarding: OnboardingData) async throws -> GeracaoPlanoResultado {
        if let generateResult { throw generateResult }
        if let planoReserva { return GeracaoPlanoResultado(plano: planoReserva, reserva: true) }
        guard let stored else { throw PlanoErro.desconhecido }
        return GeracaoPlanoResultado(plano: stored, reserva: false, anterior: planoAnterior)
    }

    func usarReserva(_ plano: Plano) async throws {
        if let usarReservaError { throw usarReservaError }
        stored = plano
    }

    func proporNovo(para onboarding: OnboardingData, noLugarDe atual: Plano) async throws -> Plano {
        ultimoPedidoDeNovo = onboarding
        if let generateResult { throw generateResult }
        guard let planoNovo else { throw PlanoErro.desconhecido }
        return planoNovo
    }

    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado {
        adjustCallCount += 1
        lastAdjust = (resumo, feedback)
        if let adjustError { throw adjustError }
        return adjustResultado ?? AjustePlanoResultado(plano: plano, ajustado: true)
    }

    func aplicarAjuste(_ plano: Plano) async throws {
        if let aplicarAjusteError { throw aplicarAjusteError }
        stored = plano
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
