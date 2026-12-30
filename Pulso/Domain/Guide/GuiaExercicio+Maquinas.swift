/// Exercícios em máquinas. Os textos ainda esperam a revisão de um profissional.
extension GuiaExercicio {
    static let legPress = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Pés no meio da plataforma"),
            detalhe: String(localized: "Na largura dos ombros. Muito baixos, eles forçam mais os joelhos."),
            cena: .legPressDeLado, destaque: .pes, tipo: .correcao,
            de: PoseGuia(descida: 0.6, pes: 0), para: PoseGuia(descida: 0.6)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Joelhos na direção dos pés, sem deixar cair para dentro."),
            cena: .legPressDeLado, destaque: .pernas, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Quadril colado no banco"),
            detalhe: String(localized: "Se ele descolar lá embaixo, você desceu demais."),
            cena: .legPressDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 1.3, curva: 0.4, balanco: 1), para: PoseGuia(descida: 0.95)
        ),
        DicaGuia(
            titulo: String(localized: "Não trave os joelhos"),
            detalhe: String(localized: "Pare um pouco antes de esticar a perna toda."),
            cena: .legPressDeLado, destaque: .joelhos, tipo: .correcao,
            de: PoseGuia(joelhos: 0), para: PoseGuia(descida: 0.12)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre com o pé inteiro"),
            detalhe: String(localized: "Sem tirar o calcanhar da plataforma. Se sentir dor, pare."),
            cena: .legPressDeLado, destaque: .pernas, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let cadeiraExtensora = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Joelho na linha do eixo"),
            detalhe: String(localized: "Ajuste o encosto até o joelho ficar ao lado da peça que gira."),
            cena: .extensoraDeLado, destaque: .joelhos, tipo: .correcao,
            de: PoseGuia(joelhos: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Rolo perto do pé"),
            detalhe: String(localized: "Ele fica logo acima do tornozelo, e não no meio da canela."),
            cena: .extensoraDeLado, destaque: .pes, tipo: .correcao,
            de: PoseGuia(pes: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Estique as pernas"),
            detalhe: String(localized: "Suba sem dar tranco e segure um instante em cima."),
            cena: .extensoraDeLado, destaque: .pernas, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Não levante o quadril"),
            detalhe: String(localized: "Se ele sair do banco, o peso está alto."),
            cena: .extensoraDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.8, balanco: 1), para: PoseGuia(descida: 0.8)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Sem deixar o peso cair. Se sentir dor, pare."),
            cena: .extensoraDeLado, destaque: .pernas, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let panturrilhaEmPe = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Só a ponta do pé no apoio"),
            detalhe: String(localized: "O calcanhar fica livre, sem nada embaixo."),
            cena: .panturrilhaDeLado, destaque: .pes, tipo: .correcao,
            de: PoseGuia(descida: 0.33, pes: 0), para: PoseGuia(descida: 0.33)
        ),
        DicaGuia(
            titulo: String(localized: "Suba na ponta dos pés"),
            detalhe: String(localized: "O mais alto que conseguir. Segure um instante em cima."),
            cena: .panturrilhaDeLado, destaque: .panturrilhas, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Joelhos quase esticados"),
            detalhe: String(localized: "Não dobre os joelhos para dar impulso."),
            cena: .panturrilhaDeLado, destaque: .joelhos, tipo: .correcao,
            de: PoseGuia(descida: 0.33, joelhos: 0), para: PoseGuia(descida: 0.33)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Até sentir puxar atrás da perna. Se sentir dor, pare."),
            cena: .panturrilhaDeLado, destaque: .panturrilhas, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let tricepsNaPolia = triceps(
        cena: .tricepsBarraDeLado, final: String(localized: "Leve a barra até perto das coxas.")
    )
    static let tricepsNaCorda = triceps(
        cena: .tricepsCordaDeLado, final: String(localized: "No final, abra um pouco as pontas da corda.")
    )

    private static func triceps(cena: DicaGuia.Cena, final: String) -> GuiaExercicio {
        GuiaExercicio(dicas: [
            DicaGuia(
                titulo: String(localized: "Cotovelos parados"),
                detalhe: String(localized: "Eles ficam ao lado do corpo. Só o antebraço se mexe."),
                cena: cena, destaque: .bracos, tipo: .correcao, de: PoseGuia(bracos: 0), para: PoseGuia()
            ),
            DicaGuia(
                titulo: String(localized: "Estique os braços"), detalhe: final,
                cena: cena, destaque: .bracos, tipo: .movimento, de: PoseGuia(), para: PoseGuia(descida: 1)
            ),
            DicaGuia(
                titulo: String(localized: "Não se jogue no peso"),
                detalhe: String(localized: "Se precisar empurrar com o corpo, o peso está alto."),
                cena: cena, destaque: .coluna, tipo: .correcao,
                de: PoseGuia(descida: 0.7, curva: 0.4, balanco: 1), para: PoseGuia(descida: 0.7)
            ),
            DicaGuia(
                titulo: String(localized: "Volte devagar"),
                detalhe: String(localized: "Até as mãos chegarem na altura do peito. Se sentir dor, pare."),
                cena: cena, destaque: .bracos, tipo: .movimento, de: PoseGuia(descida: 1), para: PoseGuia()
            ),
        ])
    }
}
