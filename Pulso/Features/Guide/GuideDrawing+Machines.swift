import SwiftUI

/// Movimentos nas máquinas: leg press, cadeira extensora, panturrilha em pé e
/// tríceps na polia.
extension GuideDrawing {
    func legPressDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.legPress(pose)
        let trilho = CorpoGuia.trilho, alto = CorpoGuia.altoDaPlataforma
        chao(0.48)
        // O trilho e o que segura a máquina em pé.
        linha([PontoCorpo(x: 0, y: 0.08), PontoCorpo(x: 0.42, y: 0.5)], 0.022, equipamento)
        linha([PontoCorpo(x: 0.42, y: 0.5), PontoCorpo(x: 0.42, y: 0)], 0.022, equipamento)
        linha([PontoCorpo(x: -0.18, y: 0.1), PontoCorpo(x: -0.18, y: 0)], 0.03, equipamento)
        linha([PontoCorpo(x: -0.36, y: 0.24), PontoCorpo(x: -0.36, y: 0)], 0.022, equipamento)

        // O banco, parado mesmo quando o quadril descola dele.
        let firme = CorpoGuia.legPress(PoseGuia())
        let tras = PontoCorpo(x: 0, y: 0).andando(0.078, graus: firme.inclinacao - 90)
        linha([firme.quadril + tras, firme.ombro.andando(0.1, graus: firme.inclinacao) + tras], 0.04, equipamento)
        linha([firme.quadril + tras, PontoCorpo(x: firme.quadril.x + 0.05, y: firme.quadril.y - 0.078)], 0.04, equipamento)

        // A plataforma encosta na sola, com a anilha atrás.
        let meio = firme.quadril + trilho * ((juntas.tornozelo - firme.quadril).x + (juntas.tornozelo - firme.quadril).y)
            * 0.5.squareRoot() + trilho * 0.058
        circulo(meio + trilho * 0.05, 0.1, equipamento.opacity(0.55))
        linha([meio + alto * -0.13, meio + alto * 0.15], 0.03, equipamento)

        let sola = juntas.tornozelo + trilho * 0.026
        pernaDeLado(juntas, ate: sola + alto * 0.11, calcanhar: sola + alto * -0.04)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose, olhar: 0.6)
        bracoDeLado(juntas)
    }

    func extensoraDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.extensora(pose)
        let eixo = CorpoGuia.eixoDaExtensora
        let banco = CorpoGuia.extensora(PoseGuia())
        chao()
        linha([PontoCorpo(x: -0.12, y: 0.27), PontoCorpo(x: -0.12, y: 0)], 0.03, equipamento)
        linha([PontoCorpo(x: -0.24, y: 0.285), PontoCorpo(x: 0.02, y: 0.285)], 0.04, equipamento)
        linha([
            PontoCorpo(x: banco.quadril.x - 0.08, y: 0.31), PontoCorpo(x: banco.ombro.x - 0.075, y: 0.68),
        ], 0.04, equipamento)

        // O braço da máquina gira no eixo e leva o rolo.
        let canela = (juntas.tornozelo - juntas.joelho) * (1 / CorpoGuia.perna)
        let frente = PontoCorpo(x: -canela.y, y: canela.x)
        let rolo = juntas.joelho + canela * misturar(0.11, 0.215, pose.pes) + frente * 0.062
        linha([eixo, eixo + canela * misturar(0.11, 0.215, pose.pes), rolo], 0.02, equipamento)
        circulo(eixo, 0.075, equipamento)

        let sola = juntas.tornozelo + canela * 0.028
        pernaDeLado(juntas, ate: sola + frente * 0.105, calcanhar: sola + frente * -0.04)
        circulo(rolo, 0.034, equipamento)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
    }

    func panturrilhaDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.panturrilha(pose)
        let poste = 0.33, ombreira = juntas.ombro.y + 0.05
        chao()
        linha([PontoCorpo(x: poste, y: 0), PontoCorpo(x: poste, y: 1.12)], 0.03, equipamento)
        preencher([
            PontoCorpo(x: 0.025, y: 0), PontoCorpo(x: 0.2, y: 0),
            PontoCorpo(x: 0.2, y: CorpoGuia.degrau - 0.012), PontoCorpo(x: 0.025, y: CorpoGuia.degrau - 0.012),
        ], equipamento)

        let ponta = CorpoGuia.pontaDoPe(pose), giro = CorpoGuia.giroDoPe(pose)
        linha([ponta.andando(0.13, graus: giro - 90), ponta, PontoCorpo(x: ponta.x + 0.035, y: ponta.y)], 0.04, cor(.pes))
        linha([juntas.tornozelo, juntas.joelho], 0.064, cor(.panturrilhas))
        coxaDeLado(juntas)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        linha([PontoCorpo(x: juntas.ombro.x, y: ombreira), PontoCorpo(x: poste, y: ombreira)], 0.022, equipamento)
        linha([PontoCorpo(x: juntas.ombro.x - 0.045, y: ombreira), PontoCorpo(x: juntas.ombro.x + 0.05, y: ombreira)], 0.05, equipamento)
        bracoDeLado(juntas)
    }

    func tricepsDeLado(_ pose: PoseGuia, corda: Bool) {
        let juntas = CorpoGuia.triceps(pose)
        let polia = PontoCorpo(x: 0.26, y: 1.04)
        chao()
        linha([PontoCorpo(x: 0.36, y: 0), PontoCorpo(x: 0.36, y: 1.06), PontoCorpo(x: 0.26, y: 1.06)], 0.03, equipamento)
        circulo(polia, 0.03, equipamento)
        linha([polia, juntas.mao], 0.01, equipamento)
        pernaEmPe(juntas)
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose)
        bracoDeLado(juntas)
        guard corda else { return circulo(juntas.mao, 0.028, equipamento) }
        // A mão segura a corda, e a ponta sobra embaixo.
        let vao = polia - juntas.mao
        let cabo = vao * (1 / max(vao.tamanho, 0.0001))
        linha([juntas.mao + cabo * 0.1, juntas.mao + cabo * -0.03], 0.02, equipamento)
        circulo(juntas.mao + cabo * -0.04, 0.02, equipamento)
        circulo(juntas.mao, 0.024, cor(.bracos))
    }
}
