import Testing
@testable import Pulso

struct PlanoTrocaTests {
    private let novo = Exercicio(
        id: "novo", ordem: 99, nome: "Supino inclinado", series: 3, repsAlvo: "10-12",
        cargaAlvoKg: 14, descansoSegundos: 75, observacoes: nil
    )

    @Test func trocaOExercicioMantendoAOrdemDoOriginal() throws {
        let plano = try #require(Plano.exemplo.substituindo(exercicioId: "2", por: novo))
        let exercicios = plano.treinos[0].exercicios
        #expect(exercicios.map(\.id) == ["1", "novo"])
        #expect(exercicios[1].ordem == 2)
        #expect(exercicios[1].nome == "Supino inclinado")
    }

    @Test func naoMexeNosOutrosExerciciosNemNosOutrosDias() throws {
        let plano = try #require(Plano.exemplo.substituindo(exercicioId: "2", por: novo))
        #expect(plano.treinos[0].exercicios[0] == Plano.exemplo.treinos[0].exercicios[0])
        #expect(plano.treinos[1] == Plano.exemplo.treinos[1])
        #expect(plano.treinos[2] == Plano.exemplo.treinos[2])
    }

    @Test func idInexistenteDevolveNil() {
        #expect(Plano.exemplo.substituindo(exercicioId: "nao-existe", por: novo) == nil)
    }
}
