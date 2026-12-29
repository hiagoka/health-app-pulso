import Testing
@testable import Pulso

@MainActor
struct WorkoutSessionViewModelSwapTests {
    private let novo = Exercicio(
        id: "novo", ordem: 1, nome: "Supino inclinado", series: 3, repsAlvo: "10-12",
        cargaAlvoKg: 14, descansoSegundos: 75, observacoes: nil
    )

    @Test func aplicarPlanoAdotaOTreinoAtualizadoDoMesmoDia() throws {
        let viewModel = WorkoutSessionViewModel(treino: .exemplo, repository: MockWorkoutSessionRepository())
        let plano = try #require(Plano.exemplo.substituindo(exercicioId: "1", por: novo))

        viewModel.aplicarPlano(plano)

        #expect(viewModel.exercicios.map(\.id) == ["novo", "2"])
        #expect(viewModel.treino.diaIndex == Treino.exemplo.diaIndex)
    }

    /// A troca devolve o plano inteiro, com os pausados.
    @Test func aplicarPlanoNaoTrazDeVoltaOExercicioPausado() throws {
        let viewModel = WorkoutSessionViewModel(treino: .exemplo, repository: MockWorkoutSessionRepository())
        var plano = try #require(Plano.exemplo.substituindo(exercicioId: "1", por: novo))
        plano.treinos[0].exercicios[1].emPausa = true

        viewModel.aplicarPlano(plano)

        #expect(viewModel.exercicios.map(\.id) == ["novo"])
    }

    @Test func aplicarPlanoSemOMesmoDiaNaoMudaNada() {
        let viewModel = WorkoutSessionViewModel(treino: .exemplo, repository: MockWorkoutSessionRepository())
        var plano = Plano.exemplo
        plano.treinos.removeAll { $0.diaIndex == Treino.exemplo.diaIndex }

        viewModel.aplicarPlano(plano)

        #expect(viewModel.treino == .exemplo)
    }

    @Test func serieJaRegistradaDeOutroExercicioContinuaValendoDepoisDaTroca() async throws {
        let viewModel = WorkoutSessionViewModel(treino: .exemplo, repository: MockWorkoutSessionRepository())
        await viewModel.carregar()
        await viewModel.logSerie(exercicio: Treino.exemplo.exercicios[1], numero: 1, cargaKg: 15, repeticoes: 10, rpe: 6)

        viewModel.aplicarPlano(try #require(Plano.exemplo.substituindo(exercicioId: "1", por: novo)))

        let triceps = try #require(viewModel.exercicios.first { $0.id == "2" })
        #expect(viewModel.registros(for: triceps).count == 1)
    }
}
