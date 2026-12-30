import Foundation

/// A posição do boneco num instante, de 0 a 1 em cada medida. As duas pontas de
/// uma dica são poses, e a animação passa por tudo que há entre elas.
struct PoseGuia: Equatable, Sendable {
    /// 0 em pé, 1 no fundo do agachamento.
    var descida = 0.0
    /// 0 com a coluna reta, 1 com as costas arredondadas.
    var curva = 0.0
    /// 0 com os ombros caídos, 1 com o peito aberto.
    var peito = 1.0
    /// 0 com os pés juntos, 1 na largura dos ombros.
    var pes = 1.0
    /// 0 com os joelhos caindo para dentro, 1 na direção dos pés.
    var joelhos = 1.0

    func entre(_ outra: PoseGuia, _ fracao: Double) -> PoseGuia {
        func meio(_ campo: KeyPath<PoseGuia, Double>) -> Double {
            self[keyPath: campo] + (outra[keyPath: campo] - self[keyPath: campo]) * fracao
        }
        return PoseGuia(
            descida: meio(\.descida), curva: meio(\.curva), peito: meio(\.peito), pes: meio(\.pes), joelhos: meio(\.joelhos)
        )
    }
}

/// Um ponto do corpo, em alturas da pessoa: `y` sobe a partir do chão e `x` vai
/// para a frente dela (de lado) ou para a direita da tela (de frente).
struct PontoCorpo: Equatable, Sendable {
    var x: Double
    var y: Double

    /// - Parameter graus: a partir da vertical, para a frente.
    func andando(_ distancia: Double, graus: Double) -> PontoCorpo {
        let radianos = graus * .pi / 180
        return PontoCorpo(x: x + distancia * sin(radianos), y: y + distancia * cos(radianos))
    }

    func distancia(_ outro: PontoCorpo) -> Double { hypot(x - outro.x, y - outro.y) }
}

/// As juntas do corpo num agachamento, com os ossos sempre do mesmo tamanho.
struct CorpoGuia: Equatable, Sendable {
    static let canela = 0.25
    static let coxa = 0.25
    static let tronco = 0.29
    /// Onde a carga fica sobre o pé: é o que mantém a pessoa em equilíbrio.
    static let meioDoPe = 0.06

    var tornozelo = PontoCorpo(x: 0, y: 0.04)
    var joelho: PontoCorpo
    var quadril: PontoCorpo
    var ombro: PontoCorpo
    /// Inclinação do tronco para a frente, em graus.
    var inclinacao: Double

    init(_ pose: PoseGuia) {
        joelho = tornozelo.andando(Self.canela, graus: 30 * pose.descida)
        quadril = joelho.andando(Self.coxa, graus: -90 * pose.descida)
        // O tronco inclina só o bastante para o ombro voltar para cima do pé.
        inclinacao = asin((Self.meioDoPe - quadril.x) / Self.tronco) * 180 / .pi
        ombro = quadril.andando(Self.tronco, graus: inclinacao)
    }
}
