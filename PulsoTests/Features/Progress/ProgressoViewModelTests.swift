import Foundation
import Testing
@testable import Pulso

@MainActor
struct ProgressoViewModelTests {
    private func makeViewModel(
        plano: Plano? = .exemplo, sessoes: [SessaoTreino] = SessaoTreino.exemploHistorico()
    ) -> ProgressoViewModel {
        ProgressoViewModel(
            planRepository: MockPlanRepository(stored: plano),
            workoutRepository: MockWorkoutSessionRepository(concluidas: sessoes)
        )
    }

    @Test func comecaCarregando() {
        #expect(makeViewModel().estado == .carregando)
    }

    @Test func comHistoricoFicaProntoEEscolheOPrimeiroExercicio() async {
        let viewModel = makeViewModel()
        await viewModel.carregar()

        guard case .pronto(let resumo) = viewModel.estado else {
            Issue.record("esperava estado pronto")
            return
        }
        #expect(resumo.totalTreinos == 12)
        #expect(viewModel.exercicioSelecionado == resumo.exercicios.first)
        #expect(viewModel.exercicioSelecionado != nil)
    }

    @Test func semSessoesFicaVazio() async {
        let viewModel = makeViewModel(sessoes: [])
        await viewModel.carregar()
        #expect(viewModel.estado == .vazio)
    }

    @Test func semPlanoFicaVazio() async {
        let viewModel = makeViewModel(plano: nil)
        await viewModel.carregar()
        #expect(viewModel.estado == .vazio)
    }

    @Test func recargaMantemOExercicioEscolhidoQuandoAindaExiste() async {
        let viewModel = makeViewModel()
        await viewModel.carregar()
        viewModel.exercicioSelecionado = "Puxada frontal"
        await viewModel.carregar()
        #expect(viewModel.exercicioSelecionado == "Puxada frontal")
    }

    @Test func exercicioEscolhidoQueSumiuVoltaParaOPrimeiro() async {
        let viewModel = makeViewModel()
        await viewModel.carregar()
        viewModel.exercicioSelecionado = "Rosca inexistente"
        await viewModel.carregar()
        #expect(viewModel.exercicioSelecionado == "Puxada frontal")
    }

    @Test func erroDeLeituraExpoeMensagem() async {
        struct RepositorioQuebrado: Error, LocalizedError { var errorDescription: String? { "sem acesso ao banco" } }
        let plano = MockPlanRepository(stored: .exemplo)
        let viewModel = ProgressoViewModel(planRepository: plano, workoutRepository: FalhaWorkoutRepository(erro: RepositorioQuebrado()))
        await viewModel.carregar()
        #expect(viewModel.estado == .erro("sem acesso ao banco"))
    }
}

/// Repositório cujo histórico sempre falha, só para o teste de erro.
@MainActor
private final class FalhaWorkoutRepository: WorkoutSessionRepository {
    let erro: any Error
    init(erro: any Error) { self.erro = erro }
    func activeSession(diaIndex: Int) async throws -> SessaoTreino? { nil }
    func start(diaIndex: Int) async throws -> SessaoTreino { throw erro }
    func logSerie(_ registro: RegistroSerie, in sessionId: String) async throws -> SessaoTreino { throw erro }
    func completeSession(_ sessionId: String) async throws -> SessaoTreino { throw erro }
    func recentSessions(limit: Int) async throws -> [SessaoTreino] { throw erro }
}
