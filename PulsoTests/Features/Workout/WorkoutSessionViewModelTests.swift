import Foundation
import Testing
@testable import Pulso

@MainActor
struct WorkoutSessionViewModelTests {
    private var treino: Treino { .exemplo }

    @Test func carregarSemSessaoAtivaIniciaUmaNova() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        #expect(viewModel.estado == .pronto)
        #expect(viewModel.sessao?.diaIndex == treino.diaIndex)
        #expect(viewModel.seriesFeitas == 0)
    }

    @Test func carregarComSessaoAtivaRetomaAsSeriesJaFeitas() async {
        let repository = MockWorkoutSessionRepository(active: .exemploEmAndamento)
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        #expect(viewModel.sessao?.id == SessaoTreino.exemploEmAndamento.id)
        #expect(viewModel.seriesFeitas == 1)
    }

    @Test func primeiroExercicioComecaComoAtualOsDemaisPendentes() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        let exercicios = viewModel.exercicios
        #expect(viewModel.status(for: exercicios[0]) == .atual)
        for restante in exercicios.dropFirst() {
            #expect(viewModel.status(for: restante) == .pendente)
        }
    }

    @Test func logSerieAtualizaStatusQuandoExercicioFicaCompleto() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        let primeiro = viewModel.exercicios[0]
        for numero in 1...primeiro.series {
            await viewModel.logSerie(exercicio: primeiro, numero: numero, cargaKg: 40, repeticoes: 10, rpe: 7)
        }

        #expect(viewModel.status(for: primeiro) == .concluido)
        #expect(viewModel.registros(for: primeiro).count == primeiro.series)
    }

    @Test func anotarEsforcoMarcaASerieRecenteSemMexerNoDescanso() async throws {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()
        #expect(viewModel.serieRecente == nil)

        let primeiro = viewModel.exercicios[0]
        await viewModel.logSerie(exercicio: primeiro, numero: 1, cargaKg: 40, repeticoes: 10)
        await viewModel.logSerie(exercicio: primeiro, numero: 2, cargaKg: 40, repeticoes: 9)
        let descanso = viewModel.restEndsAt
        await viewModel.anotarEsforco(8)

        #expect(viewModel.registros(for: primeiro).map(\.rpe) == [nil, 8])
        #expect(viewModel.registros(for: primeiro).last?.repeticoes == 9)
        #expect(viewModel.seriesFeitas == 2)
        #expect(viewModel.restEndsAt == descanso)
        let salva = try await repository.activeSession(diaIndex: treino.diaIndex)
        #expect(salva == viewModel.sessao)

        await viewModel.anotarEsforco(8)
        #expect(viewModel.serieRecente?.rpe == nil)
    }

    @Test func ultimaSerieNaoIniciaDescanso() async {
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: MockWorkoutSessionRepository())
        await viewModel.carregar()
        for exercicio in viewModel.exercicios {
            for numero in 1...exercicio.series {
                await viewModel.logSerie(exercicio: exercicio, numero: numero, cargaKg: 40, repeticoes: 10)
            }
        }
        #expect(viewModel.treinoConcluido)
        #expect(viewModel.restEndsAt == nil)
        #expect(viewModel.serieRecente != nil)
    }

    /// Segura a gravação do esforço até outra série ser registrada.
    private final class RepositorioLento: WorkoutSessionRepository {
        let base = MockWorkoutSessionRepository()
        func activeSession(diaIndex: Int) async throws -> SessaoTreino? { try await base.activeSession(diaIndex: diaIndex) }
        func start(diaIndex: Int) async throws -> SessaoTreino { try await base.start(diaIndex: diaIndex) }
        func logSerie(_ registro: RegistroSerie, in sessionId: String) async throws -> SessaoTreino {
            let sessao = try await base.logSerie(registro, in: sessionId)
            if registro.rpe != nil { try await Task.sleep(for: .milliseconds(100)) }
            return sessao
        }
        func completeSession(_ sessionId: String) async throws -> SessaoTreino { try await base.completeSession(sessionId) }
        func recentSessions(limit: Int) async throws -> [SessaoTreino] { try await base.recentSessions(limit: limit) }
    }

    @Test func esforcoQueDemoraASalvarNaoApagaASerieSeguinte() async {
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: RepositorioLento())
        await viewModel.carregar()
        let primeiro = viewModel.exercicios[0]
        await viewModel.logSerie(exercicio: primeiro, numero: 1, cargaKg: 40, repeticoes: 10)

        let esforco = Task { await viewModel.anotarEsforco(8) }
        try? await Task.sleep(for: .milliseconds(20))
        await viewModel.logSerie(exercicio: primeiro, numero: 2, cargaKg: 40, repeticoes: 9)
        await esforco.value

        #expect(viewModel.registros(for: primeiro).map(\.rpe) == [8, nil])
    }

    @Test func retomarOTreinoNaoPerguntaDeUmaSerieAntiga() async {
        let repository = MockWorkoutSessionRepository(active: .exemploEmAndamento)
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()
        await viewModel.anotarEsforco(3)

        #expect(viewModel.serieRecente == nil)
        #expect(viewModel.sessao?.registros.first?.rpe == 7)
    }

    @Test func logSerieIniciaODescanso() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        let exercicio = viewModel.exercicios[0]
        #expect(viewModel.restRemaining() == nil)
        await viewModel.logSerie(exercicio: exercicio, numero: 1, cargaKg: 40, repeticoes: 10, rpe: 7)

        let agora = Date()
        #expect(viewModel.restRemaining(at: agora) != nil)
        let depoisDoDescanso = agora.addingTimeInterval(TimeInterval(viewModel.restTotal(for: exercicio) + 1))
        #expect(viewModel.restRemaining(at: depoisDoDescanso) == nil)
    }

    @Test func pularDescansoLimpaOContador() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()
        let exercicio = viewModel.exercicios[0]
        await viewModel.logSerie(exercicio: exercicio, numero: 1, cargaKg: 40, repeticoes: 10, rpe: 7)

        #expect(viewModel.restRemaining() != nil)
        viewModel.pularDescanso()
        #expect(viewModel.restRemaining() == nil)
    }

    @Test func treinoConcluidoQuandoTodasAsSeriesDeTodosOsExerciciosForamFeitas() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        #expect(viewModel.treinoConcluido == false)
        for exercicio in viewModel.exercicios {
            for numero in 1...exercicio.series {
                await viewModel.logSerie(exercicio: exercicio, numero: numero, cargaKg: exercicio.cargaAlvoKg, repeticoes: 10, rpe: 7)
            }
        }
        #expect(viewModel.treinoConcluido)
        #expect(viewModel.exercicioAtual == nil)
    }

    @Test func concluirTreinoMarcaASessaoComoConcluida() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        let concluida = await viewModel.concluirTreino()
        #expect(concluida?.concluida == true)
        #expect(viewModel.sessao?.concluida == true)
    }

    @Test func elapsedCrescComOTempoAntesDeConcluir() async {
        let repository = MockWorkoutSessionRepository()
        let viewModel = WorkoutSessionViewModel(treino: treino, repository: repository)
        await viewModel.carregar()

        let inicio = viewModel.sessao!.iniciadaEm
        #expect(viewModel.elapsed(at: inicio.addingTimeInterval(90)) == 90)
    }
}
