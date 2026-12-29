import Foundation
import Testing
@testable import Pulso

struct PlanoPausaTests {
    private func exercicio(carga: Double, series: Int = 3) -> Exercicio {
        Exercicio(
            id: "x", ordem: 1, nome: "Supino", series: series, repsAlvo: "10", cargaAlvoKg: carga,
            descansoSegundos: nil, observacoes: nil, emPausa: true
        )
    }

    /// Planos gravados no iPhone antes da pausa não têm o campo.
    @Test func leExercicioGravadoAntesDaPausa() throws {
        let json = #"{"id":"1","ordem":1,"nome":"Supino","series":3,"repsAlvo":"10","cargaAlvoKg":20}"#
        let lido = try JSONDecoder().decode(Exercicio.self, from: Data(json.utf8))
        #expect(!lido.pausado)
    }

    @Test(arguments: [(40.0, 36.0), (10.5, 9.0), (16, 14), (5, 4.5), (3, 2.5), (1, 0.5), (0.5, 0.5)])
    func voltaMaisLeve(antes: Double, depois: Double) {
        let volta = exercicio(carga: antes).voltandoDaPausa
        #expect(volta.cargaAlvoKg == depois)
        #expect(volta.series == 3)
        #expect(!volta.pausado)
    }

    @Test func semCargaVoltaComUmaSerieAMenos() {
        #expect(exercicio(carga: 0).voltandoDaPausa.series == 2)
        #expect(exercicio(carga: 0, series: 2).voltandoDaPausa.series == 2)
    }

    @Test func pausadosSaemDosTreinosMasFicamNoPlano() {
        var plano = Plano.exemplo
        let pausado = plano.treinos[0].exercicios[0].nome
        plano.treinos[0].exercicios[0].emPausa = true

        #expect(plano.pausados.map(\.nome) == [pausado])
        #expect(!plano.semPausados.treinos[0].exercicios.map(\.nome).contains(pausado))
        #expect(plano.voltandoPausados.pausados.isEmpty)
        #expect(plano.voltandoPausados.treinos[1] == plano.treinos[1])
    }

    @Test func diaTodoEmPausaSaiDaSemana() {
        var plano = Plano.exemplo
        for indice in plano.treinos[0].exercicios.indices { plano.treinos[0].exercicios[indice].emPausa = true }

        #expect(plano.semPausados.treinos.map(\.diaIndex) == [2, 3])
        #expect(SemanaTreinos(plano: plano, sessoes: []).proximoDia == 2)
    }

    @Test func planoTodoEmPausaNaoTemProximoTreino() {
        var plano = Plano.exemplo
        for t in plano.treinos.indices {
            for e in plano.treinos[t].exercicios.indices { plano.treinos[t].exercicios[e].emPausa = true }
        }
        #expect(plano.semPausados.treinos.isEmpty)
        #expect(SemanaTreinos(plano: plano, sessoes: []).proximoDia == nil)
    }

    @Test func pausasVemAntesDosOutrosAjustes() {
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].cargaAlvoKg = 42.5
        novo.treinos[2].exercicios[0].emPausa = true
        #expect(novo.mudancas(desde: .exemplo).map(\.tipo) == [.pausa, .carga(de: 40, para: 42.5)])
        // Já estava em pausa: não é novidade.
        #expect(novo.mudancas(desde: novo).isEmpty)
    }
}
