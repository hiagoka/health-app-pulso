import Testing
@testable import Pulso

struct MudancaExercicioTests {
    @Test func planoIgualNaoTemMudancas() {
        #expect(Plano.exemplo.mudancas(desde: .exemplo).isEmpty)
    }

    @Test func encontraCargaSeriesERepeticoes() {
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].cargaAlvoKg = 42.5
        novo.treinos[1].exercicios[0].series = 3
        novo.treinos[2].exercicios[0].repsAlvo = "7-9"

        let mudancas = novo.mudancas(desde: .exemplo)
        #expect(mudancas.map(\.tipo) == [
            .carga(de: 40, para: 42.5), .series(de: 4, para: 3), .repeticoes(de: "6-8", para: "7-9"),
        ])
        #expect(mudancas.map(\.nome) == ["Supino reto", "Puxada frontal", "Agachamento"])
    }

    /// O exercício novo vem com outro id e outra carga: conta como uma troca só.
    @Test func trocaNaoViraMudancaDeCarga() {
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].id = "novo"
        novo.treinos[0].exercicios[0].nome = "Supino com halteres"
        novo.treinos[0].exercicios[0].cargaAlvoKg = 36

        #expect(novo.mudancas(desde: .exemplo).map(\.tipo) == [.troca(anterior: "Supino reto")])
    }
}
