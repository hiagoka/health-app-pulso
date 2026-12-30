/// Exercícios em que a postura depende só da pessoa. Os textos ainda esperam a
/// revisão de um profissional.
extension GuiaExercicio {
    static let flexaoDeBraco = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Corpo em linha reta"),
            detalhe: String(localized: "Mãos abaixo dos ombros. Contraia a barriga para o quadril não cair."),
            cena: .flexaoDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(balanco: 1), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Cotovelos na diagonal"),
            detalhe: String(localized: "Visto de cima: não abra os braços em linha com os ombros."),
            cena: .flexaoDeCima, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 1, bracos: 0), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Desça o corpo inteiro"),
            detalhe: String(localized: "Peito perto do chão, com o corpo reto o tempo todo."),
            cena: .flexaoDeLado, destaque: .peito, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre o chão"),
            detalhe: String(localized: "Se ficar difícil, apoie os joelhos. Se sentir dor, pare."),
            cena: .flexaoDeLado, destaque: .peito, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let prancha = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Cotovelos abaixo dos ombros"),
            detalhe: String(localized: "Antebraços apoiados no chão, apontando para a frente."),
            cena: .pranchaDeLado, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(bracos: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Não deixe o quadril cair"),
            detalhe: String(localized: "O corpo faz uma linha reta da cabeça aos pés."),
            cena: .pranchaDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(balanco: 1), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Nem levante demais"),
            detalhe: String(localized: "Com o quadril alto, a barriga trabalha menos."),
            cena: .pranchaDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(balanco: -1), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Contraia a barriga"),
            detalhe: String(localized: "Segure e respire normalmente. Se sentir dor, pare."),
            cena: .pranchaDeLado, destaque: .barriga, tipo: .movimento,
            de: PoseGuia(balanco: 0.15), para: PoseGuia()
        ),
    ])

    static let remadaBaixa = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Estufe o peito"),
            detalhe: String(localized: "Pés apoiados, joelhos um pouco dobrados e coluna reta."),
            cena: .remadaBaixaDeLado, destaque: .peito, tipo: .correcao,
            de: PoseGuia(curva: 0.8, peito: 0), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Puxe com os cotovelos"),
            detalhe: String(localized: "Leve a alça até a barriga, com os cotovelos perto do corpo."),
            cena: .remadaBaixaDeLado, destaque: .costas, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Não balance o corpo"),
            detalhe: String(localized: "Se precisar jogar o tronco para trás, o peso está alto."),
            cena: .remadaBaixaDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 1, balanco: 1), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Volte devagar"),
            detalhe: String(localized: "Estique os braços sem arredondar as costas. Se sentir dor, pare."),
            cena: .remadaBaixaDeLado, destaque: .bracos, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let roscaDireta = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Cotovelos parados"),
            detalhe: String(localized: "Eles ficam ao lado do corpo. Só o antebraço se mexe."),
            cena: .roscaDiretaDeLado, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 0.85, bracos: 0), para: PoseGuia(descida: 0.85)
        ),
        DicaGuia(
            titulo: String(localized: "Não balance o corpo"),
            detalhe: String(localized: "Se precisar de impulso para subir, o peso está alto."),
            cena: .roscaDiretaDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.7, balanco: 1), para: PoseGuia(descida: 0.7)
        ),
        DicaGuia(
            titulo: String(localized: "Suba sem pressa"),
            detalhe: String(localized: "Leve a barra até perto dos ombros."),
            cena: .roscaDiretaDeLado, destaque: .bracos, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Até quase esticar os braços. Se sentir dor, pare."),
            cena: .roscaDiretaDeLado, destaque: .bracos, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])

    static let roscaMartelo = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Segure como um martelo"),
            detalhe: String(localized: "As palmas das mãos ficam viradas uma para a outra."),
            cena: .roscaMarteloDeLado, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 0.5, pegada: 0), para: PoseGuia(descida: 0.5)
        ),
        DicaGuia(
            titulo: String(localized: "Cotovelos parados"),
            detalhe: String(localized: "Eles ficam ao lado do corpo. Só o antebraço se mexe."),
            cena: .roscaMarteloDeLado, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 0.85, bracos: 0), para: PoseGuia(descida: 0.85)
        ),
        DicaGuia(
            titulo: String(localized: "Não balance o corpo"),
            detalhe: String(localized: "Se precisar de impulso para subir, o peso está alto."),
            cena: .roscaMarteloDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 0.7, balanco: 1), para: PoseGuia(descida: 0.7)
        ),
        DicaGuia(
            titulo: String(localized: "Suba e desça devagar"),
            detalhe: String(localized: "Sem virar as mãos no caminho. Se sentir dor, pare."),
            cena: .roscaMarteloDeLado, destaque: .bracos, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
    ])

    static let desenvolvimentoComHalteres = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Costas no encosto"),
            detalhe: String(localized: "Sentado, com a barriga firme, sem arquear a lombar."),
            cena: .desenvolvimentoDeLado, destaque: .coluna, tipo: .correcao,
            de: PoseGuia(descida: 1, curva: -0.55), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Mão em cima do cotovelo"),
            detalhe: String(localized: "O antebraço aponta para o teto do começo ao fim."),
            cena: .desenvolvimentoDeFrente, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 1, bracos: 0), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Empurre para cima"),
            detalhe: String(localized: "Estique os braços sem bater um halter no outro."),
            cena: .desenvolvimentoDeFrente, destaque: .ombros, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
        DicaGuia(
            titulo: String(localized: "Desça até as orelhas"),
            detalhe: String(localized: "Devagar, com os halteres ao lado da cabeça. Se sentir dor, pare."),
            cena: .desenvolvimentoDeFrente, destaque: .ombros, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
    ])

    static let elevacaoLateral = GuiaExercicio(dicas: [
        DicaGuia(
            titulo: String(localized: "Ombros longe das orelhas"),
            detalhe: String(localized: "Se eles encolherem, o peso está alto."),
            cena: .elevacaoLateralDeFrente, destaque: .ombros, tipo: .correcao,
            de: PoseGuia(descida: 0.8, peito: 0), para: PoseGuia(descida: 0.8)
        ),
        DicaGuia(
            titulo: String(localized: "Abra os braços"),
            detalhe: String(localized: "Cotovelos um pouco dobrados, guiando a subida."),
            cena: .elevacaoLateralDeFrente, destaque: .ombros, tipo: .movimento,
            de: PoseGuia(), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Pare na linha dos ombros"),
            detalhe: String(localized: "Não precisa subir mais que isso."),
            cena: .elevacaoLateralDeFrente, destaque: .bracos, tipo: .correcao,
            de: PoseGuia(descida: 1.5), para: PoseGuia(descida: 1)
        ),
        DicaGuia(
            titulo: String(localized: "Desça devagar"),
            detalhe: String(localized: "Sem deixar o peso cair. Se sentir dor, pare."),
            cena: .elevacaoLateralDeFrente, destaque: .ombros, tipo: .movimento,
            de: PoseGuia(descida: 1), para: PoseGuia()
        ),
    ])
}
