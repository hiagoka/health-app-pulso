import Testing
@testable import Pulso

@MainActor
struct PlanWeekViewModelTests {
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
