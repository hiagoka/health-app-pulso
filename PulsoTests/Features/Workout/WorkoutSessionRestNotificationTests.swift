import Foundation
import Testing
@testable import Pulso

@MainActor
struct WorkoutSessionRestNotificationTests {
    private func makeSUT() async -> (WorkoutSessionViewModel, MockRestNotifier) {
        let notifier = MockRestNotifier()
        let viewModel = WorkoutSessionViewModel(treino: .exemplo, repository: MockWorkoutSessionRepository())
        viewModel.restNotifier = notifier
        await viewModel.carregar()
        return (viewModel, notifier)
    }

    private func registrar(_ exercicio: Exercicio, _ numeros: ClosedRange<Int>, em viewModel: WorkoutSessionViewModel) async {
        for numero in numeros {
            await viewModel.logSerie(exercicio: exercicio, numero: numero, cargaKg: 40, repeticoes: 10)
        }
    }

    @Test func registrarSerieAgendaOAvisoDaProxima() async {
        let (viewModel, notifier) = await makeSUT()
        let primeiro = viewModel.exercicios[0]
        await registrar(primeiro, 1...1, em: viewModel)

        #expect(notifier.agendado?.terminaEm == viewModel.restEndsAt)
        #expect(notifier.agendado?.mensagem == WorkoutVoice.fimDoDescanso(exercicio: primeiro.nome, numero: 2))
    }

    @Test func ultimaSerieDoExercicioAvisaOExercicioSeguinte() async {
        let (viewModel, notifier) = await makeSUT()
        let primeiro = viewModel.exercicios[0]
        await registrar(primeiro, 1...primeiro.series, em: viewModel)

        #expect(notifier.agendado?.mensagem == "Agora é \(viewModel.exercicios[1].nome).")
    }

    @Test func ultimaSerieDoTreinoNaoDeixaAvisoNenhum() async {
        let (viewModel, notifier) = await makeSUT()
        for exercicio in viewModel.exercicios {
            await registrar(exercicio, 1...exercicio.series, em: viewModel)
        }
        #expect(viewModel.treinoConcluido)
        #expect(notifier.agendado == nil)
    }

    @Test func pularSairEConcluirCancelam() async {
        for acao in ["pular", "sair", "concluir"] {
            let (viewModel, notifier) = await makeSUT()
            await registrar(viewModel.exercicios[0], 1...1, em: viewModel)
            #expect(notifier.agendado != nil)
            switch acao {
            case "pular": viewModel.pularDescanso()
            case "sair": viewModel.sair()
            default: _ = await viewModel.concluirTreino()
            }
            #expect(notifier.agendado == nil, "\(acao)")
        }
    }

    @Test func fimNaturalNaoApagaOAvisoQueAcabouDeAparecer() async {
        let (viewModel, notifier) = await makeSUT()
        await registrar(viewModel.exercicios[0], 1...1, em: viewModel)
        viewModel.terminarDescanso()

        #expect(viewModel.restEndsAt == nil)
        #expect(notifier.cancelamentos == 0)
    }

    @Test func trocarOExercicioNoDescansoAtualizaOTexto() async throws {
        let (viewModel, notifier) = await makeSUT()
        let primeiro = viewModel.exercicios[0]
        await registrar(primeiro, 1...primeiro.series, em: viewModel)

        var novo = viewModel.exercicios[1]
        novo.id = "novo"
        novo.nome = "Tríceps francês"
        let plano = try #require(Plano.exemplo.substituindo(exercicioId: viewModel.exercicios[1].id, por: novo))
        viewModel.aplicarPlano(plano)

        #expect(notifier.agendado?.mensagem == "Agora é Tríceps francês.")
    }
}
