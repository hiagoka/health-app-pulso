import Foundation
import Testing
@testable import Pulso

@MainActor
struct PlanWeekViewModelTests {
    private func montadas(_ nome: String) throws -> WeekPlanStore {
        let defaults = try #require(UserDefaults(suiteName: nome))
        defaults.removePersistentDomain(forName: nome)
        return WeekPlanStore(defaults: defaults)
    }

    @Test func treinoIniciadoApareceEmAndamentoEDepoisFeito() async throws {
        let repository = MockWorkoutSessionRepository(active: .exemploEmAndamento)
        let viewModel = PlanWeekViewModel(workoutRepository: repository, montadas: try montadas(#function))
        #expect(viewModel.semana == nil)

        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana?.diaEmAndamento == 1)

        _ = try await repository.completeSession(SessaoTreino.exemploEmAndamento.id)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana == SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2))
    }

    /// Fechar e abrir o app não desfaz a mudança.
    @Test func aSemanaMontadaFicaGuardada() async throws {
        let montadas = try montadas(#function)
        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), montadas: montadas)
        await viewModel.carregar(plano: .exemplo)
        let agenda = try #require(viewModel.agenda)
        #expect(montadas.ler() == agenda.montada)

        let primeiro = try #require(agenda.proximo), data = try #require(agenda.data(de: primeiro))
        viewModel.guardar(agenda.colocar(Plano.exemplo.treinos[2], em: data), plano: .exemplo)
        #expect(viewModel.agenda?.proximo == Plano.exemplo.treinos[2])

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), montadas: montadas)
        await outro.carregar(plano: .exemplo)
        #expect(outro.agenda?.montada == viewModel.agenda?.montada)
    }
}
