import Foundation

/// Movimentos no chão, sentado na remada e em pé com o peso nas mãos.
extension CorpoGuia {
    // MARK: No chão

    /// De barriga para baixo, do pé ao ombro, com o quadril solto do resto.
    private static func deBrucos(alturaDoOmbro: Double, pose: PoseGuia) -> CorpoGuia {
        let tornozelo = PontoCorpo(x: -0.485, y: 0.07)
        let reto = asin((alturaDoOmbro - tornozelo.y) / (2 * perna + tronco)) * 180 / .pi
        let pernas = pose.balanco >= 0
            ? misturar(reto, reto - 9, pose.balanco)
            : misturar(reto, reto + 17, -pose.balanco)
        let joelho = tornozelo.andando(perna, graus: 90 - pernas)
        let quadril = joelho.andando(perna, graus: 90 - pernas)
        let inclinacao = 90 - asin((alturaDoOmbro - quadril.y) / tronco) * 180 / .pi
        let ombro = quadril.andando(tronco, graus: inclinacao)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: ombro, mao: ombro
        )
    }

    static func flexao(_ pose: PoseGuia) -> CorpoGuia {
        var corpo = deBrucos(alturaDoOmbro: misturar(0.295, 0.11, pose.descida), pose: pose)
        corpo.mao = PontoCorpo(x: 0.255, y: 0.02, z: 0.14)
        corpo.cotovelo = corpo.inicioDoBraco.junta(ate: corpo.mao, osso: braco, polo: PontoCorpo(x: -1, y: 0.3, z: 0.6))
        return corpo
    }

    /// Apoiada nos antebraços.
    static func prancha(_ pose: PoseGuia) -> CorpoGuia {
        // Com o cotovelo longe, o ombro desce.
        let longe = 0.105 * (1 - pose.bracos)
        let chao = 0.03
        var corpo = deBrucos(alturaDoOmbro: chao + (braco * braco - longe * longe).squareRoot(), pose: pose)
        corpo.cotovelo = PontoCorpo(x: corpo.ombro.x + longe, y: chao, z: meioOmbro)
        corpo.mao = PontoCorpo(x: corpo.cotovelo.x + braco, y: chao, z: meioOmbro)
        return corpo
    }

    // MARK: Sentado

    static func remadaBaixa(_ pose: PoseGuia) -> CorpoGuia {
        let quadril = PontoCorpo(x: -0.2, y: 0.24)
        let tornozelo = PontoCorpo(x: 0.235, y: 0.22)
        let joelho = quadril.junta(ate: tornozelo, osso: perna, polo: PontoCorpo(x: 0, y: 1))
        let inclinacao = misturar(10, -4, pose.descida) - 28 * pose.balanco
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        let inicio = PontoCorpo(x: ombro.x, y: ombro.y, z: meioOmbro)

        let alcance = 2 * braco - 0.004, altura = 0.4, z = 0.03
        let longe = inicio.x + (alcance * alcance - pow(altura - inicio.y, 2) - pow(z - inicio.z, 2)).squareRoot()
        let mao = PontoCorpo(x: misturar(longe, ombro.x + 0.09, pose.descida), y: altura, z: z)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: inicio.junta(ate: mao, osso: braco, polo: PontoCorpo(x: -1, y: -0.7, z: 0.2)), mao: mao
        )
    }

    /// Sentado no banco com encosto. `descida` 1 é com os halteres embaixo.
    static func desenvolvimento(_ pose: PoseGuia) -> CorpoGuia {
        let quadril = PontoCorpo(x: 0, y: 0.3)
        let joelho = PontoCorpo(x: quadril.x + perna, y: quadril.y)
        let inclinacao = -5.0
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        let altura = misturar(80, -16, pose.descida) * .pi / 180
        // Os braços abrem um pouco à frente do corpo.
        let frente = 25 * Double.pi / 180
        let cotovelo = PontoCorpo(x: ombro.x, y: ombro.y, z: meioOmbro)
            + PontoCorpo(x: cos(altura) * sin(frente), y: sin(altura), z: cos(altura) * cos(frente)) * braco
        let torto = 42 * (1 - pose.bracos) * .pi / 180
        return CorpoGuia(
            tornozelo: PontoCorpo(x: joelho.x, y: joelho.y - perna), joelho: joelho, quadril: quadril, ombro: ombro,
            inclinacao: inclinacao, cotovelo: cotovelo,
            mao: cotovelo + PontoCorpo(x: 0, y: cos(torto), z: sin(torto)) * braco
        )
    }

    // MARK: Em pé

    private static func emPe(_ pose: PoseGuia) -> CorpoGuia {
        let tornozelo = PontoCorpo(x: 0, y: 0.04)
        // Quem joga o tronco para trás empurra o quadril para a frente.
        let joelho = tornozelo.andando(perna, graus: 6 * pose.balanco)
        let quadril = joelho.andando(perna, graus: 6 * pose.balanco)
        let inclinacao = misturar(2, -20, pose.balanco)
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: ombro, mao: ombro
        )
    }

    /// `descida` 1 é com o peso em cima.
    static func rosca(_ pose: PoseGuia) -> CorpoGuia {
        var corpo = emPe(pose)
        // O cotovelo certo fica parado; o errado vai para a frente junto com o peso.
        let cotovelo = corpo.ombro.andando(braco, graus: 180 - 50 * (1 - pose.bracos) * pose.descida)
        corpo.cotovelo = PontoCorpo(x: cotovelo.x, y: cotovelo.y, z: meioOmbro)
        corpo.mao = corpo.cotovelo.andando(braco, graus: misturar(162, 38, pose.descida))
        return corpo
    }

    /// `descida` 1 é com os braços na linha dos ombros, e mais que isso é alto demais.
    static func elevacaoLateral(_ pose: PoseGuia) -> CorpoGuia {
        var corpo = emPe(PoseGuia())
        // Ombro encolhido, perto da orelha.
        corpo.ombro.y += 0.055 * (1 - pose.peito)
        let angulo = misturar(9, 88, pose.descida)
        func osso(_ graus: Double) -> PontoCorpo {
            PontoCorpo(x: 0, y: -cos(graus * .pi / 180), z: sin(graus * .pi / 180)) * braco
        }
        corpo.cotovelo = corpo.inicioDoBraco + osso(angulo)
        corpo.mao = corpo.cotovelo + osso(angulo - 8)
        return corpo
    }
}
