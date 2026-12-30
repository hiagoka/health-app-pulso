import Foundation

/// O passo a passo de um movimento: uma dica por vez, cada uma com a sua
/// animação. Os textos ainda esperam a revisão de um profissional.
struct GuiaExercicio: Equatable, Sendable {
    var dicas: [DicaGuia]
}

struct DicaGuia: Equatable, Sendable {
    enum Vista: Sendable { case lado, frente }
    /// A parte do corpo em cor de destaque.
    enum Destaque: Sendable { case pes, peito, coluna, pernas, joelhos }
    enum Tipo: Sendable {
        /// Do jeito errado (`de`) para o certo (`para`).
        case correcao
        /// Vai e volta entre as duas poses.
        case movimento
    }

    var titulo: String
    var detalhe: String
    var vista: Vista
    var destaque: Destaque
    var tipo: Tipo
    var de: PoseGuia
    var para: PoseGuia

    static let duracao: TimeInterval = 6
    private static let ciclo: TimeInterval = 3

    /// Quanto do caminho entre `de` e `para` já foi feito.
    func fracao(em tempo: TimeInterval) -> Double {
        let t = tempo.truncatingRemainder(dividingBy: Self.ciclo)
        switch tipo {
        case .correcao:
            return Self.suave((t - 1) / 0.6) - Self.suave((t - 2.8) / 0.2)
        case .movimento:
            return Self.suave(t / 1.2) - Self.suave((t - 1.5) / 1.2)
        }
    }

    func pose(em tempo: TimeInterval) -> PoseGuia { de.entre(para, fracao(em: tempo)) }

    /// Começa e termina devagar.
    private static func suave(_ valor: Double) -> Double {
        let v = min(max(valor, 0), 1)
        return v * v * (3 - 2 * v)
    }
}

extension GuiaExercicio {
    /// O guia do exercício, ou `nil` se ainda não há um para o movimento dele.
    static func para(_ nome: String) -> GuiaExercicio? {
        let nome = nome.chaveDeNome
        guard nome.contains("agachamento"), !outrosAgachamentos.contains(where: nome.contains) else { return nil }
        return .agachamento
    }

    /// Têm outra posição dos pés, do peso ou do tronco: este desenho ensinaria errado.
    private static let outrosAgachamentos = [
        "bulgaro", "goblet", "sumo", "hack", "smith", "salto", "unilateral", "halter", "frontal", "front", "pistol",
        "isometrico", "parede", "maquina", "overhead", "afundo", "kettlebell", "elastico", "sissy", "corporal", "sem peso",
    ]

    static let agachamento = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Abra os pés"),
            detalhe: String(localized: "Na largura dos ombros, com as pontas um pouco para fora."),
            vista: .frente, destaque: .pes, tipo: .correcao, de: PoseGuia(pes: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Ombros para trás e olhar para a frente."),
            vista: .lado, destaque: .peito, tipo: .correcao, de: PoseGuia(curva: 0.45, peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Deixe a coluna reta"),
            detalhe: String(localized: "O tronco inclina um pouco, mas as costas não arredondam."),
            vista: .lado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.7, curva: 1, peito: 0.2), para: PoseGuia(descida: 0.7)
        ),
        DicaGuia(
            titulo: String(localized: "Desça como se fosse sentar"),
            detalhe: String(localized: "Quadril para trás e devagar, até onde a coluna continuar reta."),
            vista: .lado, destaque: .pernas, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Joelhos na direção dos pés"),
            detalhe: String(localized: "Não deixe os joelhos caírem para dentro."),
            vista: .frente, destaque: .joelhos, tipo: .correcao,
            de: PoseGuia(descida: 0.8, joelhos: 0), para: PoseGuia(descida: 0.8)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre o chão e suba"),
            detalhe: String(localized: "Com o pé inteiro apoiado. Se sentir dor, pare."),
            vista: .lado, destaque: .pernas, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])
}
