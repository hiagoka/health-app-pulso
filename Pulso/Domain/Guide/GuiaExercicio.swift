import Foundation

/// O passo a passo de um movimento: uma dica por vez, cada uma com a sua
/// animação. Os textos ainda esperam a revisão de um profissional.
struct GuiaExercicio: Equatable, Sendable {
    var dicas: [DicaGuia]
}

struct DicaGuia: Equatable, Sendable {
    /// O movimento e de onde se olha para ele.
    enum Cena: Sendable {
        case agachamentoDeLado, agachamentoDeFrente
        case stiffDeLado
        case supinoDeLado, supinoDeCima
        case puxadaDeLado, puxadaDeCostas
        case flexaoDeLado, flexaoDeCima
        case pranchaDeLado
        case remadaBaixaDeLado
        case roscaDiretaDeLado, roscaMarteloDeLado
        case desenvolvimentoDeLado, desenvolvimentoDeFrente
        case elevacaoLateralDeFrente
        case legPressDeLado
        case extensoraDeLado
        case panturrilhaDeLado
        case tricepsBarraDeLado, tricepsCordaDeLado
    }
    /// A parte do corpo em cor de destaque.
    enum Destaque: Sendable { case pes, peito, barriga, coluna, costas, ombros, pernas, panturrilhas, joelhos, bracos }
    enum Tipo: Sendable {
        /// Do jeito errado (`de`) para o certo (`para`).
        case correcao
        /// Vai e volta entre as duas poses.
        case movimento
    }

    var titulo: String
    var detalhe: String
    var cena: Cena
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
        return porMovimento.first { movimento in
            movimento.tem.allSatisfy(nome.contains) && !movimento.naoTem.contains(where: nome.contains)
        }?.guia
    }

    /// Uma variação com outra posição do corpo ou do peso fica de fora: o desenho
    /// ensinaria errado.
    private static let porMovimento: [(tem: [String], naoTem: [String], guia: GuiaExercicio)] = [
        (["agachamento"], [
            "bulgaro", "goblet", "sumo", "hack", "smith", "salto", "unilateral", "halter", "frontal", "front", "pistol",
            "isometrico", "parede", "maquina", "overhead", "afundo", "kettlebell", "elastico", "sissy", "corporal", "sem peso",
        ], .agachamento),
        (["stiff"], ["halter", "unilateral", "kettlebell", "elastico", "smith", "sumo", "polia", "cabo"], .stiff),
        (["supino", "halter"], [
            "inclinado", "declinado", "maquina", "fechad", "neutr", "unilateral", "alternado", "chao", "solo", "bola", "pullover",
        ], .supinoComHalteres),
        (["puxada"], [
            "tras", "nuca", "triangulo", "unilateral", "invers", "invertid", "supinad", "fechad", "neutr", "corda", "elastico",
            "fixa", "gravit", "assistid", "baixa", "estendid", "esticad", "retos",
        ], .puxadaPelaFrente),
        (["flexao", "braco"], [
            "joelho", "inclinad", "declinad", "diamante", "parede", "banco", "elevad", "fechad", "abert", "arqueiro", "palma",
            "unilateral", "um braco", "bola", "pike", "carga", "peso", "maos juntas",
        ], .flexaoDeBraco),
        (["prancha"], [
            "lateral", "dinamic", "alta", "toque", "elevac", "estendid", "esticad", "bola", "polichinelo", "escalador", "remada",
            "invers", "reversa", "copenhag", "joelho", "salto", "rotac",
        ], .prancha),
        (["remada", "baixa"], ["unilateral", "abert", "barra", "invers", "supinad", "halter", "elastico"], .remadaBaixa),
        (["rosca", "direta"], [
            "halter", "polia", "cabo", "scott", "unilateral", "invers", "banco", "inclinad", "concentrad", "alternad",
            "maquina", "elastico", "martelo", "sentad",
        ], .roscaDireta),
        (["rosca", "martelo"], ["corda", "polia", "cabo", "banco", "inclinad", "cruzad", "scott", "elastico", "sentad"], .roscaMartelo),
        (["desenvolvimento", "halter"], ["em pe", "unilateral", "arnold", "alternad", "neutr"], .desenvolvimentoComHalteres),
        (["elevacao", "lateral"], [
            "polia", "cabo", "maquina", "unilateral", "inclinad", "sentad", "banco", "elastico", "quadril", "perna", "deitad",
            "frontal", "prancha",
        ], .elevacaoLateral),
        (["leg press"], [
            "panturrilha", "gemeos", "unilateral", "uma perna", "horizontal", "vertical", "sentad", "deitad", "sumo",
        ], .legPress),
        (["extensora"], ["unilateral", "uma perna", "isometri", "alternad"], .cadeiraExtensora),
        (["panturrilha", "em pe"], [
            "halter", "barra", "livre", "smith", "unilateral", "uma perna", "leg press", "sentad", "degrau", "elastico", "solo",
        ], .panturrilhaEmPe),
        (["triceps", "corda"], outroTriceps, .tricepsNaCorda),
        (["triceps", "polia"], outroTriceps, .tricepsNaPolia),
        (["triceps", "pulley"], outroTriceps, .tricepsNaPolia),
    ]

    private static let outroTriceps = [
        "testa", "frances", "unilateral", "coice", "invers", "supinad", "cabeca", "overhead", "acima", "tras", "banco",
        "mergulho", "deitad", "sentad", "ajoelhad", "cruzad", "polia baixa",
    ]

    static let agachamento = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Abra os pés"),
            detalhe: String(localized: "Na largura dos ombros, com as pontas um pouco para fora."),
            cena: .agachamentoDeFrente, destaque: .pes, tipo: .correcao, de: PoseGuia(pes: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Ombros para trás e olhar para a frente."),
            cena: .agachamentoDeLado, destaque: .peito, tipo: .correcao, de: PoseGuia(curva: 0.45, peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Deixe a coluna reta"),
            detalhe: String(localized: "O tronco inclina um pouco, mas as costas não arredondam."),
            cena: .agachamentoDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.7, curva: 1, peito: 0.2), para: PoseGuia(descida: 0.7)
        ),
        DicaGuia(
            titulo: String(localized: "Desça como se fosse sentar"),
            detalhe: String(localized: "Quadril para trás e devagar, até onde a coluna continuar reta."),
            cena: .agachamentoDeLado, destaque: .pernas, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Joelhos na direção dos pés"),
            detalhe: String(localized: "Não deixe os joelhos caírem para dentro."),
            cena: .agachamentoDeFrente, destaque: .joelhos, tipo: .correcao,
            de: PoseGuia(descida: 0.8, joelhos: 0), para: PoseGuia(descida: 0.8)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre o chão e suba"),
            detalhe: String(localized: "Com o pé inteiro apoiado. Se sentir dor, pare."),
            cena: .agachamentoDeLado, destaque: .pernas, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let stiff = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Em pé, com a barra encostada nas coxas e os ombros para trás."),
            cena: .stiffDeLado, destaque: .peito, tipo: .correcao, de: PoseGuia(curva: 0.45, peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Leve o quadril para trás"),
            detalhe: String(localized: "Joelhos só um pouco dobrados. Desça até sentir puxar atrás da coxa."),
            cena: .stiffDeLado, destaque: .pernas, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Deixe a coluna reta"),
            detalhe: String(localized: "Se as costas começarem a arredondar, você já desceu demais."),
            cena: .stiffDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.85, curva: 1, peito: 0.2), para: PoseGuia(descida: 0.85)
        ),
        DicaGuia(
            titulo: String(localized: "Barra perto das pernas"),
            detalhe: String(localized: "Ela desce quase raspando. Longe do corpo, pesa nas costas."),
            cena: .stiffDeLado, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 0.7, bracos: 0), para: PoseGuia(descida: 0.7)
        ),
        DicaGuia(
            titulo: String(localized: "Suba com o quadril"),
            detalhe: String(localized: "Empurre o quadril para a frente até ficar em pé. Se sentir dor, pare."),
            cena: .stiffDeLado, destaque: .pernas, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let supinoComHalteres = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Pés firmes no chão"),
            detalhe: String(localized: "Eles seguram o corpo no banco."),
            cena: .supinoDeLado, destaque: .pes, tipo: .correcao, de: PoseGuia(pes: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Ombros para trás e para baixo, apoiados no banco."),
            cena: .supinoDeLado, destaque: .peito, tipo: .correcao, de: PoseGuia(peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Cotovelos na diagonal"),
            detalhe: String(localized: "Visto de cima: não abra os braços em linha com os ombros."),
            cena: .supinoDeCima, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 1, bracos: 0), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Até os halteres chegarem perto do peito, sem perder o controle."),
            cena: .supinoDeLado, destaque: .peito, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre para cima"),
            detalhe: String(localized: "Sem bater um halter no outro. Se sentir dor, pare."),
            cena: .supinoDeLado, destaque: .peito, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let puxadaPelaFrente = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Abra as mãos"),
            detalhe: String(localized: "Segure a barra um pouco além da largura dos ombros."),
            cena: .puxadaDeCostas, destaque: .bracos, tipo: .correcao, de: PoseGuia(bracos: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Coxas presas no apoio, pés no chão e olhar para a frente."),
            cena: .puxadaDeLado, destaque: .peito, tipo: .correcao, de: PoseGuia(curva: 0.6, peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Puxe com os cotovelos"),
            detalhe: String(localized: "Leve eles para baixo, até a barra chegar perto do alto do peito."),
            cena: .puxadaDeCostas, destaque: .costas, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Não balance o corpo"),
            detalhe: String(localized: "Se precisar jogar o tronco para trás, o peso está alto."),
            cena: .puxadaDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 1, balanco: 1), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Solte devagar"),
            detalhe: String(localized: "Deixe os braços esticarem com controle. Se sentir dor, pare."),
            cena: .puxadaDeLado, destaque: .bracos, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])
}
