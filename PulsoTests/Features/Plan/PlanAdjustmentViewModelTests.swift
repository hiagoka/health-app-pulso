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
        return (PlanAdjustmentViewModel(plano: plano(), planRepository: repository, workoutRepository: workout), repository)
    }

    /// Repositório que propõe subir o supino de 40 para 42,5 kg.
    private func comProposta() -> (MockPlanRepository, Plano) {
        var novo = plano()
        novo.treinos[0].exercicios[0].cargaAlvoKg = 42.5
        let repository = MockPlanRepository(stored: plano())
        repository.adjustResultado = AjustePlanoResultado(plano: novo, ajustado: true)
        return (repository, novo)
    }

    @Test func semTreinosNemComentarioNaoChamaOServidor() async throws {
        let (viewModel, repository) = try await makeViewModel()
        await viewModel.ajustar()

        #expect(viewModel.estado == .semTreinos)
        #expect(repository.adjustCallCount == 0)
    }

    @Test func mostraAPropostaSemGravar() async throws {
        let (repository, novo) = comProposta()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()

        guard case .proposta(let proposto, let mudancas) = viewModel.estado else {
            Issue.record("esperava uma proposta")
            return
        }
        #expect(proposto == novo)
        #expect(mudancas.map(\.tipo) == [.carga(de: 40, para: 42.5)])
        #expect(repository.stored == plano())
        #expect(repository.lastAdjust?.resumo.treinosConcluidos == 1)
        #expect(repository.lastAdjust?.feedback == nil)
    }

    @Test func aceitarGravaAProposta() async throws {
        let (repository, novo) = comProposta()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()
        await viewModel.aceitar()

        #expect(viewModel.estado == .aplicado(novo))
        #expect(repository.stored == novo)
    }

    @Test func falhaAoGravarNaoDizQueAplicou() async throws {
        struct DiscoCheio: Error {}
        let (repository, _) = comProposta()
        repository.aplicarAjusteError = DiscoCheio()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()
        await viewModel.aceitar()

        guard case .erro = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(repository.stored == plano())
    }

    @Test func planoIgualViraSemMudancas() async throws {
        let (viewModel, _) = try await makeViewModel(sessoes: [sessaoConcluida()])
        await viewModel.ajustar()
        #expect(viewModel.estado == .semMudancas)
    }

    @Test func comentarioSozinhoJaBasta() async throws {
        let (viewModel, repository) = try await makeViewModel()
        viewModel.feedback = "  Estou com dor no ombro \n"
        await viewModel.ajustar()

        #expect(repository.lastAdjust?.feedback == "Estou com dor no ombro")
    }

    /// Comentar depois da proposta não pode somar o ajuste duas vezes.
    @Test func comentarioParteDoPlanoAtualENaoDaProposta() async throws {
        let (repository, _) = comProposta()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()
        viewModel.feedback = "O supino está leve"
        await viewModel.ajustar()

        #expect(repository.adjustCallCount == 2)
        guard case .proposta(_, let mudancas) = viewModel.estado else {
            Issue.record("esperava uma proposta")
            return
        }
        #expect(mudancas.map(\.tipo) == [.carga(de: 40, para: 42.5)])
    }

    @Test func comentarioGrandeDemaisEhCortadoNoLimite() async throws {
        let (viewModel, repository) = try await makeViewModel()
        viewModel.feedback = String(repeating: "a", count: PlanAdjustmentViewModel.limiteFeedback + 40)
        await viewModel.ajustar()

        #expect(repository.lastAdjust?.feedback?.count == PlanAdjustmentViewModel.limiteFeedback)
    }

    @Test func servidorSemConseguirAjustarViraErro() async throws {
        let repository = MockPlanRepository()
        repository.adjustResultado = AjustePlanoResultado(plano: plano(), ajustado: false)
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()

        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
    }

    @Test func erroTipadoExpoeAMensagemEDaParaTentarDeNovo() async throws {
        let (repository, novo) = comProposta()
        repository.adjustError = AjusteErro.semConexao
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()
        #expect(viewModel.estado == .erro(AjusteErro.semConexao.errorDescription!))

        repository.adjustError = nil
        await viewModel.ajustar()
        #expect(viewModel.estado == .proposta(novo, novo.mudancas(desde: plano())))
    }

    @Test func erroDesconhecidoTambemMostraMensagem() async throws {
        struct ErroQualquer: Error {}
        let repository = MockPlanRepository()
        repository.adjustError = ErroQualquer()
        let (viewModel, _) = try await makeViewModel(repository: repository, sessoes: [sessaoConcluida()])
        await viewModel.ajustar()

        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
    }
}
