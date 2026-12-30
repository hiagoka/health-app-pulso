import Foundation
import Testing
@testable import Pulso

struct GuiaExercicioTests {
    @Test(arguments: ["Agachamento livre com barra", "AGACHAMENTO", "Agachamento com Barra"])
    func agachamentoTemGuia(nome: String) {
        #expect(GuiaExercicio.para(nome) == .agachamento)
    }

    /// Mostrar o movimento errado é pior que não mostrar nenhum.
    @Test(arguments: ["Agachamento búlgaro", "Agachamento goblet", "Agachamento sumô", "Agachamento no Smith", "Leg press", "Supino reto"])
    func outrosMovimentosFicamSemGuia(nome: String) {
        #expect(GuiaExercicio.para(nome) == nil)
    }

    @Test func osOssosNaoMudamDeTamanhoEAPessoaFicaEmEquilibrio() {
        for descida in stride(from: 0.0, through: 1, by: 0.1) {
            let corpo = CorpoGuia(PoseGuia(descida: descida))
            #expect(abs(corpo.tornozelo.distancia(corpo.joelho) - CorpoGuia.canela) < 0.0001)
            #expect(abs(corpo.joelho.distancia(corpo.quadril) - CorpoGuia.coxa) < 0.0001)
            #expect(abs(corpo.quadril.distancia(corpo.ombro) - CorpoGuia.tronco) < 0.0001)
            #expect(abs(corpo.ombro.x - CorpoGuia.meioDoPe) < 0.0001)
        }
        // No fundo, a coxa fica na horizontal.
        let fundo = CorpoGuia(PoseGuia(descida: 1))
        #expect(abs(fundo.quadril.y - fundo.joelho.y) < 0.0001)
        #expect((30...50).contains(fundo.inclinacao))
    }

    @Test func aCorrecaoVaiDoErradoAoCertoEOMovimentoVaiEVolta() {
        let correcao = GuiaExercicio.agachamento.dicas[0]
        #expect(correcao.pose(em: 0) == correcao.de)
        #expect(correcao.pose(em: 2) == correcao.para)
        let movimento = GuiaExercicio.agachamento.dicas[3]
        #expect(movimento.pose(em: 1.3) == movimento.para)
        #expect(movimento.pose(em: 2.9) == movimento.de)
    }

    @Test func oRelogioParaEnquantoODedoSegura() {
        let inicio = Date(timeIntervalSince1970: 0)
        var relogio = GuideClock(agora: inicio)
        relogio.pausar(em: inicio + 2)
        #expect(relogio.decorrido(em: inicio + 10) == 2)
        relogio.continuar(em: inicio + 10)
        #expect(relogio.decorrido(em: inicio + 11) == 3)
    }
}
