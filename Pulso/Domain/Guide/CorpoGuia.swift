import Foundation

/// Um ponto do corpo, em alturas da pessoa: `x` vai para a frente dela, `y` sobe
/// a partir do chão e `z` se afasta do meio do corpo, para o lado.
struct PontoCorpo: Equatable, Sendable {
    var x: Double
    var y: Double
    var z = 0.0

    /// - Parameter graus: a partir da vertical, para a frente.
    func andando(_ distancia: Double, graus: Double) -> PontoCorpo {
        let radianos = graus * .pi / 180
        return PontoCorpo(x: x + distancia * sin(radianos), y: y + distancia * cos(radianos), z: z)
    }

    func distancia(_ outro: PontoCorpo) -> Double { (self - outro).tamanho }

    fileprivate var tamanho: Double { (x * x + y * y + z * z).squareRoot() }

    fileprivate static func + (a: PontoCorpo, b: PontoCorpo) -> PontoCorpo {
        PontoCorpo(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z)
    }

    fileprivate static func - (a: PontoCorpo, b: PontoCorpo) -> PontoCorpo {
        PontoCorpo(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z)
    }

    fileprivate static func * (a: PontoCorpo, fator: Double) -> PontoCorpo {
        PontoCorpo(x: a.x * fator, y: a.y * fator, z: a.z * fator)
    }

    /// A junta do meio entre `self` e `fim` (o cotovelo ou o joelho), com dois
    /// ossos do mesmo tamanho, dobrando para o lado de `polo`.
    fileprivate func junta(ate fim: PontoCorpo, osso: Double, polo: PontoCorpo) -> PontoCorpo {
        let vao = fim - self
        let direcao = vao * (1 / max(vao.tamanho, 0.0001))
        let aoLongo = polo.x * direcao.x + polo.y * direcao.y + polo.z * direcao.z
        let dobra = polo - direcao * aoLongo
        let altura = max(0, osso * osso - vao.tamanho * vao.tamanho / 4).squareRoot()
        return self + vao * 0.5 + dobra * (altura / max(dobra.tamanho, 0.0001))
    }
}

/// As juntas de um lado do corpo num movimento, com os ossos sempre do mesmo
/// tamanho. O outro lado é o espelho deste.
struct CorpoGuia: Equatable, Sendable {
    static let perna = 0.25
    static let tronco = 0.29
    static let braco = 0.145
    /// Do meio do corpo até o ombro.
    static let meioOmbro = 0.1
    /// Onde a carga fica sobre o pé: é o que mantém a pessoa em equilíbrio.
    static let meioDoPe = 0.06

    var tornozelo: PontoCorpo
    var joelho: PontoCorpo
    var quadril: PontoCorpo
    /// O alto do tronco, no meio do corpo.
    var ombro: PontoCorpo
    /// Inclinação do tronco para a frente, em graus.
    var inclinacao: Double
    var cotovelo: PontoCorpo
    var mao: PontoCorpo

    /// De onde sai o braço.
    var inicioDoBraco: PontoCorpo { PontoCorpo(x: ombro.x, y: ombro.y, z: Self.meioOmbro) }

    /// O ombro caído vem para a frente e para baixo.
    private static func ombro(quadril: PontoCorpo, inclinacao: Double, pose: PoseGuia) -> PontoCorpo {
        quadril.andando(tronco, graus: inclinacao).andando(0.035 * (1 - pose.peito), graus: inclinacao + 110)
    }

    /// Com a barra nas costas.
    static func agachamento(_ pose: PoseGuia) -> CorpoGuia {
        let tornozelo = PontoCorpo(x: 0, y: 0.04)
        let joelho = tornozelo.andando(perna, graus: 30 * pose.descida)
        let quadril = joelho.andando(perna, graus: -90 * pose.descida)
        // O tronco inclina só o bastante para o ombro voltar para cima do pé.
        let inclinacao = asin((meioDoPe - quadril.x) / tronco) * 180 / .pi
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: ombro.andando(0.15, graus: inclinacao - 158), mao: ombro.andando(0.075, graus: inclinacao - 80)
        )
    }

    /// Com a barra nas mãos: o joelho quase não dobra, e o quadril vai para trás.
    static func stiff(_ pose: PoseGuia) -> CorpoGuia {
        let tornozelo = PontoCorpo(x: 0, y: 0.04)
        let joelho = tornozelo.andando(perna, graus: 6 * pose.descida)
        let quadril = joelho.andando(perna, graus: -28 * pose.descida)
        let inclinacao = misturar(3, 78, pose.descida)
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        // Os braços ficam esticados, e a barra desce rente às pernas.
        let x = misturar(0.26, 0.08, pose.bracos)
        let vao = x - ombro.x
        let mao = PontoCorpo(x: x, y: ombro.y - (4 * braco * braco - vao * vao).squareRoot())
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: (ombro + mao) * 0.5, mao: mao
        )
    }

    /// Deitado no banco, com a cabeça para trás.
    static func supino(_ pose: PoseGuia) -> CorpoGuia {
        let quadril = PontoCorpo(x: 0.08, y: 0.272)
        let ombro = PontoCorpo(x: quadril.x - tronco, y: quadril.y)
        let tornozelo = PontoCorpo(x: 0.29, y: misturar(0.17, 0.04, pose.pes))
        let joelho = quadril.junta(ate: tornozelo, osso: perna, polo: PontoCorpo(x: 1, y: 1))
        // Em cima o braço aponta para o teto. Embaixo, fica quase deitado, na
        // diagonal do tronco, com a mão sempre acima do cotovelo.
        let altura = misturar(90, -8, pose.descida) * .pi / 180
        let abertura = misturar(88, 48, pose.bracos) * .pi / 180
        let inicio = PontoCorpo(x: ombro.x, y: ombro.y, z: meioOmbro)
        let cotovelo = inicio
            + PontoCorpo(x: cos(altura) * cos(abertura), y: sin(altura), z: cos(altura) * sin(abertura)) * braco
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: -90,
            cotovelo: cotovelo, mao: cotovelo + PontoCorpo(x: 0, y: braco)
        )
    }

    /// Sentado de frente para a máquina.
    static func puxada(_ pose: PoseGuia) -> CorpoGuia {
        let quadril = PontoCorpo(x: 0, y: 0.3)
        let joelho = PontoCorpo(x: quadril.x + perna, y: quadril.y)
        let tornozelo = PontoCorpo(x: joelho.x, y: joelho.y - perna)
        let inclinacao = -8 - 30 * pose.balanco
        let ombro = ombro(quadril: quadril, inclinacao: inclinacao, pose: pose)
        let inicio = PontoCorpo(x: ombro.x, y: ombro.y, z: meioOmbro)

        let x = misturar(0.04, ombro.x + 0.11, pose.descida)
        let z = misturar(0.06, 0.21, pose.bracos)
        // Em cima, os braços quase esticam.
        let alcance = 2 * braco - 0.004
        let topo = ombro.y + (alcance * alcance - pow(x - inicio.x, 2) - pow(z - inicio.z, 2)).squareRoot()
        let mao = PontoCorpo(x: x, y: misturar(topo, ombro.y + 0.02, pose.descida), z: z)
        return CorpoGuia(
            tornozelo: tornozelo, joelho: joelho, quadril: quadril, ombro: ombro, inclinacao: inclinacao,
            cotovelo: inicio.junta(ate: mao, osso: braco, polo: PontoCorpo(x: -0.4, y: -1, z: 0.5)), mao: mao
        )
    }
}
