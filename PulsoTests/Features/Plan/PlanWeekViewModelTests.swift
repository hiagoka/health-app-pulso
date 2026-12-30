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

        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: ordens, dias: TrainingDaysStore(defaults: defaults))
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 1)
        viewModel.guardar(.init(ordem: Plano.exemplo.treinos.reversed(), dias: [], conflitos: []), plano: .exemplo)
        #expect(viewModel.semana?.proximoDia == 3)

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: ordens, dias: TrainingDaysStore(defaults: defaults))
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

        let viewModel = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: WeekOrderStore(defaults: defaults), dias: dias)
        await viewModel.carregar(plano: .exemplo)
        #expect(viewModel.calendario?.diasDeTreino == [])
        viewModel.guardar(.init(ordem: Plano.exemplo.treinos, dias: [.segunda, .sexta], conflitos: []), plano: .exemplo)
        #expect(viewModel.calendario?.diasDeTreino == [.segunda, .sexta])

        let outro = PlanWeekViewModel(workoutRepository: MockWorkoutSessionRepository(), ordens: WeekOrderStore(defaults: defaults), dias: dias)
        await outro.carregar(plano: .exemplo)
        #expect(outro.calendario?.diasDeTreino == [.segunda, .sexta])
    }
}
