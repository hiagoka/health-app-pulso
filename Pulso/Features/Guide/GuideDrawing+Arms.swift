import SwiftUI

/// Movimentos com o peso nas mãos: roscas, desenvolvimento e elevação lateral.
extension GuideDrawing {
    func roscaDeLado(_ pose: PoseGuia, martelo: Bool) {
        let juntas = CorpoGuia.rosca(pose)
        chao()
        if !martelo { circulo(juntas.mao, 0.1, equipamento.opacity(0.55)) }
        pernaEmPe(juntas)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        if martelo {
            halterDeLado(juntas, pegada: pose.pegada)
        } else {
            circulo(juntas.mao, 0.026, equipamento)
        }
    }

    /// Com a palma para dentro, o halter cruza o antebraço. Com ela para a frente,
    /// ele aponta para quem olha, e só se vê a ponta.
    private func halterDeLado(_ juntas: CorpoGuia, pegada: Double) {
        let dx = juntas.mao.x - juntas.cotovelo.x, dy = juntas.mao.y - juntas.cotovelo.y
        let tamanho = max(hypot(dx, dy), 0.0001)
        func ponta(_ aoLongo: Double, _ dentro: Double) -> PontoCorpo {
            PontoCorpo(
                x: juntas.mao.x + (-dy * aoLongo + dx * dentro) / tamanho,
                y: juntas.mao.y + (dx * aoLongo + dy * dentro) / tamanho
            )
        }
        let metade = 0.07 * sin(pegada * .pi / 2)
        linha([ponta(-metade, 0), ponta(metade, 0)], 0.024, equipamento)
        for lado in [-metade, metade] { linha([ponta(lado, -0.028), ponta(lado, 0.028)], 0.045, equipamento) }
        circulo(juntas.mao, 0.024, cor(.bracos))
    }

    func desenvolvimentoDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.desenvolvimento(pose)
        chao()
        linha([PontoCorpo(x: 0, y: 0.21), PontoCorpo(x: 0, y: 0)], 0.03, equipamento)
        linha([PontoCorpo(x: -0.07, y: 0.225), PontoCorpo(x: 0.13, y: 0.225)], 0.04, equipamento)
        linha([PontoCorpo(x: -0.085, y: 0.25), PontoCorpo(x: -0.115, y: 0.6)], 0.04, equipamento)
        let pe = juntas.tornozelo
        pernaDeLado(juntas, ate: PontoCorpo(x: pe.x + 0.1, y: 0.012), calcanhar: PontoCorpo(x: pe.x - 0.04, y: 0.012))
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.05, equipamento)
        circulo(juntas.mao, 0.02, corpo)
    }

    func desenvolvimentoDeFrente(_ pose: PoseGuia) {
        let juntas = CorpoGuia.desenvolvimento(pose)
        let ombro = juntas.ombro.y, quadril = juntas.quadril.y
        chao()
        preencher([
            PontoCorpo(x: -0.075, y: ombro + 0.03), PontoCorpo(x: 0.075, y: ombro + 0.03),
            PontoCorpo(x: 0.075, y: quadril), PontoCorpo(x: -0.075, y: quadril),
        ], Theme.Colors.surfaceElevated, borda: 0.06)
        sentadoDeFrente(quadril: quadril)
        troncoDeFrente(ombro: ombro, quadril: quadril)
        cabecaDeFrente(ombro: ombro)
        bracosDeFrente(juntas)
        ombrosDeFrente(juntas)
        for lado in [-1.0, 1.0] { halterDeitado(espelhado(juntas.mao, lado)) }
    }

    func elevacaoLateralDeFrente(_ pose: PoseGuia) {
        let juntas = CorpoGuia.elevacaoLateral(pose)
        let firme = CorpoGuia.elevacaoLateral(PoseGuia()).ombro.y
        chao()
        for lado in [-1.0, 1.0] {
            func ponto(_ x: Double, _ y: Double) -> PontoCorpo { PontoCorpo(x: lado * x, y: y) }
            linha([ponto(0.085, 0.015), ponto(0.11, 0.008)], 0.05, cor(.pes))
            linha([ponto(0.085, 0.04), ponto(0.075, juntas.joelho.y)], 0.058, corpo)
            linha([ponto(0.075, juntas.joelho.y), ponto(0.06, juntas.quadril.y)], 0.08, corpo)
        }
        troncoDeFrente(ombro: juntas.ombro.y, quadril: juntas.quadril.y)
        // A cabeça não sobe junto com o ombro encolhido.
        cabecaDeFrente(ombro: firme)
        bracosDeFrente(juntas)
        ombrosDeFrente(juntas)
        for lado in [-1.0, 1.0] {
            circulo(espelhado(juntas.mao, lado), 0.046, equipamento)
            circulo(espelhado(juntas.mao, lado), 0.022, corpo)
        }
    }
}
