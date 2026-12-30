import Foundation
import Testing
@testable import Pulso

struct GuiaExercicioTests {
    @Test(arguments: ["Agachamento livre com barra", "AGACHAMENTO", "Agachamento com Barra"])
    func agachamentoTemGuia(nome: String) {
        #expect(GuiaExercicio.para(nome) == .agachamento)
    }

    @Test func cadaMovimentoTemOSeuGuia() {
        #expect(GuiaExercicio.para("Stiff com barra") == .stiff)
        #expect(GuiaExercicio.para("Supino reto com halteres") == .supinoComHalteres)
        for nome in ["Puxada alta pela frente", "Puxada alta na máquina", "Puxada aberta"] {
            #expect(GuiaExercicio.para(nome) == .puxadaPelaFrente)
        }
        #expect(GuiaExercicio.para("Flexão de braço solo") == .flexaoDeBraco)
        #expect(GuiaExercicio.para("Prancha abdominal") == .prancha)
        #expect(GuiaExercicio.para("Remada baixa com triângulo") == .remadaBaixa)
        #expect(GuiaExercicio.para("Rosca direta com barra") == .roscaDireta)
        #expect(GuiaExercicio.para("Rosca martelo com halteres") == .roscaMartelo)
        #expect(GuiaExercicio.para("Desenvolvimento com halteres") == .desenvolvimentoComHalteres)
        #expect(GuiaExercicio.para("Elevação lateral com halteres") == .elevacaoLateral)
    }

    /// Mostrar o movimento errado é pior que não mostrar nenhum.
    @Test(arguments: [
        "Agachamento búlgaro", "Agachamento goblet", "Agachamento sumô", "Agachamento no Smith", "Leg press",
        "Supino reto com barra", "Supino inclinado com halteres", "Supino máquina", "Stiff unilateral", "Stiff com halteres",
        "Puxada com triângulo", "Puxada supinada", "Puxada por trás da nuca",
        "Remada curvada", "Prancha lateral", "Flexão de braço com joelhos apoiados", "Rosca direta com halteres",
        "Rosca concentrada", "Desenvolvimento militar com barra", "Elevação frontal", "Elevação lateral na polia",
    ])
    func outrosMovimentosFicamSemGuia(nome: String) {
        #expect(GuiaExercicio.para(nome) == nil)
    }

    private static let etapas = Array(stride(from: 0.0, through: 1, by: 0.1))

    @Test(arguments: etapas)
    func osOssosNaoMudamDeTamanho(descida: Double) {
        let pose = PoseGuia(descida: descida)
        func igual(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.0001 }
        for corpo in [
            CorpoGuia.agachamento(pose), .stiff(pose), .supino(pose), .puxada(pose), .flexao(pose), .prancha(pose),
            .remadaBaixa(pose), .rosca(pose), .desenvolvimento(pose), .elevacaoLateral(pose),
        ] {
            #expect(igual(corpo.tornozelo.distancia(corpo.joelho), CorpoGuia.perna))
            #expect(igual(corpo.joelho.distancia(corpo.quadril), CorpoGuia.perna))
            #expect(igual(corpo.quadril.distancia(corpo.ombro), CorpoGuia.tronco))
        }
        for corpo in [
            CorpoGuia.supino(pose), .puxada(pose), .flexao(pose), .prancha(pose), .remadaBaixa(pose), .rosca(pose),
            .desenvolvimento(pose), .elevacaoLateral(pose),
        ] {
            #expect(igual(corpo.inicioDoBraco.distancia(corpo.cotovelo), CorpoGuia.braco))
            #expect(igual(corpo.cotovelo.distancia(corpo.mao), CorpoGuia.braco))
        }
        let stiff = CorpoGuia.stiff(pose)
        #expect(igual(stiff.ombro.distancia(stiff.mao), 2 * CorpoGuia.braco))
        // A carga fica em cima do pé, senão a pessoa cairia.
        #expect(igual(CorpoGuia.agachamento(pose).ombro.x, CorpoGuia.meioDoPe))
        #expect((0...0.1).contains(stiff.mao.x))
    }

    @Test func oFundoDeCadaMovimento() {
        let fundo = PoseGuia(descida: 1)
        let agachamento = CorpoGuia.agachamento(fundo)
        #expect(abs(agachamento.quadril.y - agachamento.joelho.y) < 0.0001)
        #expect((30...50).contains(agachamento.inclinacao))
        // No stiff o quadril vai para trás e continua alto.
        let stiff = CorpoGuia.stiff(fundo)
        #expect(stiff.quadril.x < -0.05 && stiff.quadril.y > 0.45)
        // Na puxada, o cotovelo termina abaixo da mão.
        let puxada = CorpoGuia.puxada(fundo)
        #expect(puxada.cotovelo.y < puxada.mao.y)
    }

    @Test func noChaoOCorpoCertoFazUmaLinhaReta() {
        for corpo in [CorpoGuia.flexao(PoseGuia()), .prancha(PoseGuia())] {
            let reto = corpo.tornozelo.distancia(corpo.ombro)
            #expect(abs(reto - (2 * CorpoGuia.perna + CorpoGuia.tronco)) < 0.0001)
        }
        let caido = CorpoGuia.prancha(PoseGuia(balanco: 1)), alto = CorpoGuia.prancha(PoseGuia(balanco: -1))
        let certo = CorpoGuia.prancha(PoseGuia())
        #expect(caido.quadril.y < certo.quadril.y && certo.quadril.y < alto.quadril.y)
        #expect(caido.quadril.y > 0.05)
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
