import SwiftUI

/// Movimentos no banco e na máquina: supino com halteres e puxada.
extension GuideDrawing {
    // MARK: Supino

    func supinoDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.supino(pose)
        chao()
        linha([PontoCorpo(x: -0.41, y: 0.2), PontoCorpo(x: 0.12, y: 0.2)], 0.04, equipamento)
        for x in [-0.32, 0.04] { linha([PontoCorpo(x: x, y: 0.19), PontoCorpo(x: x, y: 0)], 0.022, equipamento) }

        // Fora do chão, o pé aponta para baixo.
        let pe = juntas.tornozelo
        pernaDeLado(
            juntas, ate: PontoCorpo(x: pe.x + 0.115, y: pe.y - misturar(0.07, 0.028, pose.pes)),
            calcanhar: PontoCorpo(x: pe.x - 0.03, y: pe.y - 0.028)
        )
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose, olhar: 1)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.055, equipamento)
        circulo(juntas.mao, 0.02, corpo)
    }

    /// A cabeça fica para cima na tela.
    func supinoDeCima(_ pose: PoseGuia) {
        let juntas = CorpoGuia.supino(pose)
        func deCima(_ ponto: PontoCorpo, _ lado: Double = 1) -> PontoCorpo {
            PontoCorpo(x: lado * ponto.z, y: 0.42 - ponto.x)
        }
        let ombro = deCima(juntas.ombro).y, quadril = deCima(juntas.quadril).y

        preencher([
            PontoCorpo(x: -0.075, y: ombro + 0.21), PontoCorpo(x: 0.075, y: ombro + 0.21),
            PontoCorpo(x: 0.075, y: quadril - 0.05), PontoCorpo(x: -0.075, y: quadril - 0.05),
        ], Theme.Colors.surfaceElevated, borda: 0.04)
        for lado in [-1.0, 1.0] {
            let joelho = PontoCorpo(x: lado * 0.12, y: deCima(juntas.joelho).y)
            linha([joelho, PontoCorpo(x: lado * 0.13, y: joelho.y - 0.07)], 0.05, corpo)
            linha([PontoCorpo(x: lado * 0.06, y: quadril), joelho], 0.08, corpo)
        }
        troncoDeFrente(ombro: ombro, quadril: quadril)
        cabecaDeFrente(ombro: ombro)
        for lado in [-1.0, 1.0] {
            let mao = deCima(juntas.mao, lado)
            linha([deCima(juntas.inicioDoBraco, lado), deCima(juntas.cotovelo, lado)], 0.05, cor(.bracos))
            halterDeitado(mao)
        }
    }

    // MARK: Puxada

    private var alturaDaMaquina: Double { 1.0 }

    func puxadaDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.puxada(pose)
        chao()
        linha([
            PontoCorpo(x: 0.4, y: 0), PontoCorpo(x: 0.4, y: alturaDaMaquina), PontoCorpo(x: 0.04, y: alturaDaMaquina),
        ], 0.03, equipamento)
        linha([PontoCorpo(x: 0.04, y: alturaDaMaquina), juntas.mao], 0.01, equipamento)
        linha([PontoCorpo(x: 0, y: 0.21), PontoCorpo(x: 0, y: 0)], 0.03, equipamento)
        linha([PontoCorpo(x: -0.09, y: 0.225), PontoCorpo(x: 0.1, y: 0.225)], 0.04, equipamento)
        // O apoio que prende as coxas.
        linha([PontoCorpo(x: 0.17, y: 0.38), PontoCorpo(x: 0.4, y: 0.38)], 0.02, equipamento)

        let pe = juntas.tornozelo
        pernaDeLado(juntas, ate: PontoCorpo(x: pe.x + 0.1, y: 0.012), calcanhar: PontoCorpo(x: pe.x - 0.04, y: 0.012))
        circulo(PontoCorpo(x: 0.17, y: 0.38), 0.036, equipamento)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.026, equipamento)
    }

    func puxadaDeCostas(_ pose: PoseGuia) {
        let juntas = CorpoGuia.puxada(pose)
        let ombro = juntas.ombro.y, quadril = juntas.quadril.y, barra = juntas.mao.y
        chao()
        linha([PontoCorpo(x: 0, y: alturaDaMaquina + 0.02), PontoCorpo(x: 0, y: barra)], 0.01, equipamento)
        sentadoDeFrente(quadril: quadril)

        // De costas, a cabeça e o tronco ficam na frente da barra.
        linha([
            PontoCorpo(x: -0.38, y: barra - 0.05), PontoCorpo(x: -0.3, y: barra),
            PontoCorpo(x: 0.3, y: barra), PontoCorpo(x: 0.38, y: barra - 0.05),
        ], 0.022, equipamento)
        for lado in [-1.0, 1.0] {
            let mao = espelhado(juntas.mao, lado)
            linha([espelhado(juntas.inicioDoBraco, lado), espelhado(juntas.cotovelo, lado), mao], 0.048, cor(.bracos))
            circulo(mao, 0.03, cor(.bracos))
        }
        troncoDeFrente(ombro: ombro, quadril: quadril)
        cabecaDeFrente(ombro: ombro)
        if destaque == .costas {
            for lado in [-1.0, 1.0] {
                preencher([
                    PontoCorpo(x: lado * 0.1, y: ombro - 0.06), PontoCorpo(x: lado * 0.02, y: ombro - 0.1),
                    PontoCorpo(x: lado * 0.02, y: quadril + 0.07), PontoCorpo(x: lado * 0.07, y: quadril + 0.1),
                ], foco)
            }
        }
    }

    /// As pernas e o assento, iguais de frente e de costas.
    func sentadoDeFrente(quadril: Double) {
        linha([PontoCorpo(x: 0, y: 0.21), PontoCorpo(x: 0, y: 0)], 0.04, equipamento)
        for lado in [-1.0, 1.0] {
            linha([PontoCorpo(x: lado * 0.11, y: quadril - 0.03), PontoCorpo(x: lado * 0.12, y: 0.02)], 0.055, corpo)
            linha([PontoCorpo(x: lado * 0.05, y: quadril), PontoCorpo(x: lado * 0.11, y: quadril - 0.02)], 0.07, corpo)
        }
        linha([PontoCorpo(x: -0.1, y: 0.225), PontoCorpo(x: 0.1, y: 0.225)], 0.04, equipamento)
    }

    // MARK: Remada baixa

    func remadaBaixaDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.remadaBaixa(pose)
        chao()
        linha([PontoCorpo(x: 0.42, y: 0), PontoCorpo(x: 0.42, y: 0.42)], 0.03, equipamento)
        linha([PontoCorpo(x: 0.42, y: 0.37), juntas.mao], 0.01, equipamento)
        linha([PontoCorpo(x: 0.31, y: 0.14), PontoCorpo(x: 0.33, y: 0.34)], 0.025, equipamento)
        linha([PontoCorpo(x: 0.32, y: 0.2), PontoCorpo(x: 0.42, y: 0.12)], 0.02, equipamento)
        linha([PontoCorpo(x: -0.3, y: 0.165), PontoCorpo(x: 0.02, y: 0.165)], 0.04, equipamento)
        for x in [-0.24, -0.04] { linha([PontoCorpo(x: x, y: 0.15), PontoCorpo(x: x, y: 0)], 0.022, equipamento) }

        pernaDeLado(juntas, ate: PontoCorpo(x: 0.29, y: 0.31), calcanhar: PontoCorpo(x: 0.272, y: 0.185))
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        circulo(juntas.mao, 0.026, equipamento)
    }
}
