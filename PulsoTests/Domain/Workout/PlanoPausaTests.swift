import Foundation
import Testing
@testable import Pulso

struct PlanoPausaTests {
    private let agora = Date(timeIntervalSince1970: 1_800_000_000)

    private func exercicio(carga: Double, series: Int = 3, diasParado: Double? = 2) -> Exercicio {
        Exercicio(
            id: "x", ordem: 1, nome: "Supino", series: series, repsAlvo: "10", cargaAlvoKg: carga,
            descansoSegundos: nil, observacoes: nil, emPausa: true,
            pausadoEm: diasParado.map { agora.addingTimeInterval(-$0 * 86_400) }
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
        let volta = exercicio(carga: antes).voltandoDaPausa(em: agora)
        #expect(volta.cargaAlvoKg == depois)
        #expect(volta.series == 3)
        #expect(!volta.pausado)
    }

    @Test func semCargaVoltaComUmaSerieAMenos() {
        #expect(exercicio(carga: 0).voltandoDaPausa(em: agora).series == 2)
        #expect(exercicio(carga: 0, series: 2).voltandoDaPausa(em: agora).series == 2)
    }

    @Test(arguments: [(0.0, 36.0, 3), (21, 36, 3), (22, 32, 2), (56, 32, 2), (57, 28, 2), (400, 28, 2), (nil, 32, 2)])
    func quantoMaisTempoParadoMaisLeveVolta(dias: Double?, carga: Double, series: Int) {
        let volta = exercicio(carga: 40, diasParado: dias).voltandoDaPausa(em: agora)
        #expect(volta.cargaAlvoKg == carga)
        #expect(volta.pausadoEm == nil)
        #expect(exercicio(carga: 0, series: 4, diasParado: dias).voltandoDaPausa(em: agora).series == series)
    }

    @Test func dataAPausaNovaEMantemADaAntiga() {
        let antes = agora.addingTimeInterval(-30 * 86_400)
        var atual = Plano.exemplo
        atual.treinos[0].exercicios[0].emPausa = true
        atual.treinos[0].exercicios[0].pausadoEm = antes
        // O servidor devolve as pausas sem data.
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].emPausa = true
        novo.treinos[1].exercicios[0].emPausa = true

        let datado = novo.datandoPausas(desde: atual, agora: agora)
        #expect(datado.pausados.map(\.pausadoEm) == [antes, agora])
        #expect(datado.treinos[0].exercicios[1].pausadoEm == nil)

        // De uma pausa sem data continua não se sabendo quando começou.
        atual.treinos[0].exercicios[0].pausadoEm = nil
        #expect(novo.datandoPausas(desde: atual, agora: agora).pausados.map(\.pausadoEm) == [nil, agora])
    }

    @Test func tempoParadoEmPalavras() {
        let esperado = [
            0: "parado desde hoje", 1: "parado há 1 dia", 13: "parado há 13 dias",
            14: "parado há 2 semanas", 59: "parado há 8 semanas", 60: "parado há 2 meses",
        ]
        for (dias, texto) in esperado { #expect(AdjustmentVoice.parado(dias: dias) == texto) }
    }

    @Test func pausadosSaemDosTreinosMasFicamNoPlano() {
        var plano = Plano.exemplo
        let pausado = plano.treinos[0].exercicios[0].nome
        plano.treinos[0].exercicios[0].emPausa = true

        #expect(plano.pausados.map(\.nome) == [pausado])
        #expect(!plano.semPausados.treinos[0].exercicios.map(\.nome).contains(pausado))
        #expect(plano.voltandoPausados().pausados.isEmpty)
        #expect(plano.voltandoPausados().treinos[1] == plano.treinos[1])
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
