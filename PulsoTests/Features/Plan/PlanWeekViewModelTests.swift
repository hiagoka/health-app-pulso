import Foundation
import Testing
@testable import Pulso

@MainActor
struct PlanWeekViewModelTests {
    /// Fechar e abrir o app não desfaz a ordem.
    @Test func aOrdemFicaGuardada() async throws {
        let suite = "PlanWeekViewModelTests.ordem"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let ordens = WeekOrderStore(defaults: defaults)

        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: ordens)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 1)
        viewModel.ordenar(Plano.exemplo.treinos.reversed(), plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 3)

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: ordens)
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

    @Test func osDiasMarcadosFicamGuardados() async throws {
        let suite = "PlanWeekViewModelTests.dias"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let dias = TrainingDaysStore(defaults: defaults)

        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), dias: dias)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.calendario?.diasDeTreino == [])
        for dia in [DiaSemana.segunda, .quarta, .sexta, .quarta] { viewModel.marcar(dia, plano: .exemplo) }
        #expect(viewModel.calendario?.diasDeTreino == [.segunda, .sexta])

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), dias: dias)
        await outro.carregar(plano: .exemplo)
        #expect(outro.calendario?.diasDeTreino == [.segunda, .sexta])
    }
}
