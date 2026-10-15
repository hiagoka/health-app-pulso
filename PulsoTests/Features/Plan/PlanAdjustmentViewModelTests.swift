import Foundation
import Testing
@testable import Pulso

@MainActor
struct PlanAdjustmentViewModelTests {
    private func plano() -> Plano {
        var plano = Plano.exemplo
        plano.geradoEm = Date(timeIntervalSince1970: 1_000_000)
        return plano
    }

    private func sessaoConcluida() -> SessaoTreino {
        let inicio = Date(timeIntervalSince1970: 1_000_100)
        return SessaoTreino(
            id: "s1", diaIndex: 1, iniciadaEm: inicio, concluidaEm: inicio.addingTimeInterval(600),
            registros: [RegistroSerie(id: "r1", exercicioId: "1", numero: 1, cargaKg: 40, repeticoes: 10, rpe: 7, completedAt: inicio)]
        )
    }

    private func makeViewModel(
        repository: MockPlanRepository = MockPlanRepository(),
        sessoes: [SessaoTreino] = []
    ) async throws -> (PlanAdjustmentViewModel, MockPlanRepository) {
        let workout = MockWorkoutSessionRepository()
        for sessao in sessoes {
            workout.startResult = sessao
            let iniciada = try await workout.start(diaIndex: sessao.diaIndex)
            for registro in sessao.registros { _ = try await workout.logSerie(registro, in: iniciada.id) }
            _ = try await workout.completeSession(iniciada.id)
        }
        return (PlanAdjustmentViewModel(planRepository: repository, workoutRepository: workout), repository)
    }

    @Test func comecaOciosoESemFeedback() async throws {
        let (viewModel, _) = try await makeViewModel()
        #expect(viewModel.estado == .ocioso)
        #expect(viewModel.feedback.isEmpty)
        #expect(viewModel.caracteresRestantes == PlanAdjustmentViewModel.limiteFeedback)
    }

    @Test func semTreinosENemFeedbackNaoChamaOServidor() async throws {
        let (viewModel, repository) = try await makeViewModel()
        await viewModel.ajustar(plano: plano())

        #expect(viewModel.estado == .erro(AjusteErro.semDados.errorDescription!))
        #expect(repository.adjustCallCount == 0)
    }

    @Test func feedbackSozinhoJaBastaParaAjustar() async throws {
        let (viewModel, repository) = try await makeViewModel()
        viewModel.feedback = "Estou com dor no ombro"
        await viewModel.ajustar(plano: plano())

        #expect(repository.adjustCallCount == 1)
        #expect(repository.lastAdjust?.feedback == "Estou com dor no ombro")
        #expect(viewModel.estado == .aplicado(plano()))
    }

    @Test func feedbackEmBrancoVaiComoNil() async throws {
        let (viewModel, repository) = try await makeViewModel(sessoes: [sessaoConcluida()])
        viewModel.feedback = "   \n  "
        await viewModel.ajustar(plano: plano())

        #expect(repository.adjustCallCount == 1)
        #expect(repository.lastAdjust?.feedback == nil)
    }

    @Test func enviaOResumoDasSessoesDaSemana() async throws {
        let (viewModel, repository) = try await makeViewModel(sessoes: [sessaoConcluida()])
        await viewModel.ajustar(plano: plano())

        #expect(repository.lastAdjust?.resumo.treinosConcluidos == 1)
        #expect(repository.lastAdjust?.resumo.dias.first?.concluido == true)
    }

    @Test func feedbackGrandeDemaisEhCortadoNoLimite() async throws {
        let (viewModel, repository) = try await makeViewModel()
        viewModel.feedback = String(repeating: "a", count: PlanAdjustmentViewModel.limiteFeedback + 40)
        #expect(viewModel.caracteresRestantes == 0)
        await viewModel.ajustar(plano: plano())

        #expect(repository.lastAdjust?.feedback?.count == PlanAdjustmentViewModel.limiteFeedback)
    }

    @Test func ajusteNaoAplicadoViraSemMudanca() async throws {
        let repository = MockPlanRepository()
        repository.adjustResultado = AjustePlanoResultado(plano: plano(), aplicado: false)
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar(plano: plano())

        #expect(viewModel.estado == .semMudanca)
    }

    @Test func erroTipadoExpoeAMensagemAmigavel() async throws {
        let repository = MockPlanRepository()
        repository.adjustError = AjusteErro.premiumNecessario
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar(plano: plano())

        #expect(viewModel.estado == .erro(AjusteErro.premiumNecessario.errorDescription!))
    }

    @Test func erroDesconhecidoTambemMostraMensagem() async throws {
        struct ErroQualquer: Error {}
        let repository = MockPlanRepository()
        repository.adjustError = ErroQualquer()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar(plano: plano())

        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
    }

    @Test func tentarDeNovoDepoisDoErroFunciona() async throws {
        let repository = MockPlanRepository()
        repository.adjustError = AjusteErro.semConexao
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar(plano: plano())
        #expect(viewModel.estado == .erro(AjusteErro.semConexao.errorDescription!))

        repository.adjustError = nil
        await viewModel.ajustar(plano: plano())
        #expect(viewModel.estado == .aplicado(plano()))
    }
}
