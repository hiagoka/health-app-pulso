import Testing
@testable import Pulso

struct PlanoIdsTests {
    @Test func mantemOIdQuandoODiaEONomeContinuam() {
        var novo = Plano.exemplo
        for t in novo.treinos.indices {
            for e in novo.treinos[t].exercicios.indices {
                novo.treinos[t].exercicios[e].id = "novo-\(t)-\(e)"
            }
        }
        let resultado = novo.reaproveitandoIds(de: .exemplo)
        #expect(resultado.treinos[0].exercicios.map(\.id) == ["1", "2"])
        #expect(resultado.treinos[1].exercicios.map(\.id) == ["3"])
    }

    @Test func exercicioTrocadoOuEmOutroDiaFicaComIdNovo() {
        var novo = Plano.exemplo
        novo.treinos[0].exercicios[0].nome = "Supino inclinado"
        novo.treinos[0].exercicios[0].id = "inclinado"
        novo.treinos[1].exercicios[0].nome = "Supino reto" // existe só no dia 1 do plano antigo
        novo.treinos[1].exercicios[0].id = "outro-dia"

        let resultado = novo.reaproveitandoIds(de: .exemplo)
        #expect(resultado.treinos[0].exercicios[0].id == "inclinado")
        #expect(resultado.treinos[1].exercicios[0].id == "outro-dia")
    }
}
