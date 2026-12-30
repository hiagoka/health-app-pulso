import Foundation
import Testing
@testable import Pulso

@MainActor
struct PlanWeekViewModelTests {
    /// Fechar e abrir o app não desfaz a escolha.
    @Test func oTreinoEscolhidoFicaGuardado() async throws {
        let suite = "PlanWeekViewModelTests.escolha"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let escolhas = WorkoutChoiceStore(defaults: defaults)

        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), escolhas: escolhas)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 1)
        viewModel.escolher(Plano.exemplo.treinos[2], plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 3)

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), escolhas: escolhas)
        await outro.carregar(plano: .exemplo)
        #expect(outro.semana?.proximoDia == 3)
    }

    @Test func treinoIniciadoApareceEmAndamentoEDepoisFeito() async throws {
        let repository = MockWorkoutSessionRepository(active: .exemploEmAndamento)
        let viewModel = PlanWeekViewModel(workoutRepository: repository)
        #expect(viewModel.semana == nil)

        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana?.diaEmAndamento == 1)

        _ = try await repository.completeSession(SessaoTreino.exemploEmAndamento.id)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana == SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2))
    }
}
