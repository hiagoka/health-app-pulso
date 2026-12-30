import Foundation

/// Movimentos nas máquinas: leg press, cadeira extensora, panturrilha em pé e
/// tríceps na polia.
extension CorpoGuia {
    /// Para onde a plataforma do leg press anda, e o lado de cima dela.
    static let trilho = PontoCorpo(x: 0.5.squareRoot(), y: 0.5.squareRoot())
    static let altoDaPlataforma = PontoCorpo(x: -0.5.squareRoot(), y: 0.5.squareRoot())

    /// No leg press inclinado. `descida` 1 é com a plataforma embaixo, e mais que
    /// isso é fundo demais. O quadril descola do banco com `balanco`.
    static func legPress(_ pose: PoseGuia) -> CorpoGuia {
        let banco = PontoCorpo(x: -0.12, y: 0.17)
        let ombro = banco.andando(tronco, graus: -55)
        let inclinacao = -55 - 16 * pose.balanco
        let quadril = ombro.andando(tronco, graus: inclinacao + 180)
        // Com o joelho travado, a perna fica reta.
        let alcance = misturar(misturar(0.4999, 0.478, pose.joelhos), 0.345, pose.descida)
        var tornozelo = banco + trilho * alcance + altoDaPlataforma * (0.01 - 0.1 * (1 - pose.pes))
        // O pé nunca fica mais longe do que a perna alcança.
        let vao = tornozelo - quadril
        if vao.tamanho > 0.4999 { tornozelo = quadril + vao * (0.4999 / vao.tamanho) }
        let mao = PontoCorpo(x: banco.x - 0.02, y: banco.y - 0.01)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: quadril.junta(ate: tornozelo, osso: perna, polo: altoDaPlataforma),
            quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: ombro.junta(ate: mao, osso: braco, polo: PontoCorpo(x: -0.3, y: -1)), mao: mao
        )
    }

    /// O eixo que gira na cadeira extensora.
    static let eixoDaExtensora = PontoCorpo(x: 0.06, y: 0.36)

    /// `descida` 1 é com as pernas esticadas.
    static func extensora(_ pose: PoseGuia) -> CorpoGuia {
        // Longe do encosto, o joelho passa do eixo da máquina.
        let joelho = PontoCorpo(x: eixoDaExtensora.x + 0.1 * (1 - pose.joelhos), y: eixoDaExtensora.y)
        let quadril = joelho.andando(perna, graus: -90 + 17 * pose.balanco)
        let inclinacao = -10.0
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        let mao = PontoCorpo(x: quadril.x + 0.05, y: quadril.y + 0.02)
        return CorpoGuia(
            tornozelo: joelho.andando(perna, graus: misturar(188, 96, pose.descida)), joelho: joelho, quadril: quadril,
            ombro: ombro, inclinacao: inclinacao,
            cotovelo: ombro.junta(ate: mao, osso: braco, polo: PontoCorpo(x: -1, y: 0)), mao: mao
        )
    }

    /// A altura do apoio dos pés na panturrilha.
    static let degrau = 0.1

    /// Quanto o pé gira na ponta: negativo com o calcanhar abaixo do apoio.
    static func giroDoPe(_ pose: PoseGuia) -> Double { misturar(-20, 40, pose.descida) }

    /// Onde a ponta do pé fica no apoio. `pes` 0 é com o pé inteiro em cima.
    static func pontaDoPe(_ pose: PoseGuia) -> PontoCorpo {
        PontoCorpo(x: 0.05 + 0.1 * (1 - pose.pes), y: degrau + 0.02)
    }

    /// Em pé na máquina. `descida` 1 é na ponta dos pés.
    static func panturrilha(_ pose: PoseGuia) -> CorpoGuia {
        let tornozelo = pontaDoPe(pose).andando(0.1, graus: giroDoPe(pose) - 72)
        let dobra = misturar(24, 1, pose.joelhos)
        let joelho = tornozelo.andando(perna, graus: dobra)
        let quadril = joelho.andando(perna, graus: -dobra)
        let ombro = ombro(quadril: quadril, inclinacao: 2, pose: pose)
        let mao = PontoCorpo(x: ombro.x + 0.14, y: ombro.y + 0.03)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: 2,
            cotovelo: ombro.junta(ate: mao, osso: braco, polo: PontoCorpo(x: 0, y: -1)), mao: mao
        )
    }

    /// De frente para a polia. `descida` 1 é com os braços esticados.
    static func triceps(_ pose: PoseGuia) -> CorpoGuia {
        let tornozelo = PontoCorpo(x: 0, y: 0.04)
        // Quem se joga em cima do peso leva o quadril para trás.
        let joelho = tornozelo.andando(perna, graus: 3)
        let quadril = joelho.andando(perna, graus: -4 - 12 * pose.balanco)
        let inclinacao = misturar(8, 42, pose.balanco)
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        // O cotovelo certo fica ao lado do corpo; o errado vai para a frente.
        let cotovelo = ombro.andando(braco, graus: 182 - 58 * (1 - pose.bracos))
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: cotovelo, mao: cotovelo.andando(braco, graus: misturar(48, 170, pose.descida))
        )
    }
}
