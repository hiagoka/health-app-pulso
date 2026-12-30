import SwiftUI

/// Movimentos em pé: agachamento e stiff.
extension GuideDrawing {
    func agachamentoDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.agachamento(pose)
        chao()
        // A anilha fica atrás de tudo.
        circulo(juntas.mao, 0.13, equipamento.opacity(0.55))
        pernaEmPe(juntas)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.022, equipamento)
    }

    func agachamentoDeFrente(_ pose: PoseGuia) {
        let juntas = CorpoGuia.agachamento(pose)
        let ombro = juntas.ombro.y
        let barra = ombro + 0.03
        let pe = 0.045 + 0.09 * pose.pes
        // Em pé, o joelho fica entre o quadril e o pé. Embaixo, abre com o pé.
        let aberto = 0.065 + (pe - 0.065) * 0.6 + 0.05 * pose.descida
        let joelho = misturar(0.035, aberto, pose.joelhos)

        chao()
        linha([PontoCorpo(x: -0.44, y: barra), PontoCorpo(x: 0.44, y: barra)], 0.02, equipamento)
        for lado in [-1.0, 1.0] {
            func ponto(_ x: Double, _ y: Double) -> PontoCorpo { PontoCorpo(x: lado * x, y: y) }
            linha([ponto(0.4, barra - 0.11), ponto(0.4, barra + 0.11)], 0.04, equipamento)

            linha([ponto(pe, 0.015), ponto(pe + 0.03, 0.008)], 0.05, cor(.pes))
            linha([ponto(pe, 0.04), ponto(joelho, juntas.joelho.y)], 0.058, corpo)
            linha([ponto(joelho, juntas.joelho.y), ponto(0.06, juntas.quadril.y)], 0.08, cor(.pernas))
            if destaque == .joelhos { circulo(ponto(joelho, juntas.joelho.y), 0.05, foco) }

            linha([ponto(0.105, ombro - 0.01), ponto(0.2, ombro - 0.1), ponto(0.2, barra)], 0.045, corpo)
            circulo(ponto(0.2, barra), 0.03, corpo)
        }
        troncoDeFrente(ombro: ombro, quadril: juntas.quadril.y)
        cabecaDeFrente(ombro: ombro)
    }

    func stiffDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.stiff(pose)
        chao()
        circulo(juntas.mao, 0.13, equipamento.opacity(0.55))
        pernaEmPe(juntas)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose, olhar: 0.75)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.026, equipamento)
    }
}
