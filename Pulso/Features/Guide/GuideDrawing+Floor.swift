import SwiftUI

/// Movimentos no chão: flexão de braço e prancha.
extension GuideDrawing {
    private func corpoDeBrucos(_ juntas: CorpoGuia, _ pose: PoseGuia) {
        chao(0.53)
        // Apoiado na ponta dos pés.
        let pe = juntas.tornozelo
        pernaDeLado(juntas, ate: PontoCorpo(x: pe.x + 0.005, y: 0.014), calcanhar: PontoCorpo(x: pe.x - 0.025, y: pe.y + 0.02))
        troncoDeLado(juntas, pose)
        cabecaDeLado(juntas, pose, olhar: 1)
    }

    func flexaoDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.flexao(pose)
        corpoDeBrucos(juntas, pose)
        bracoDeLado(juntas)
        linha([PontoCorpo(x: juntas.mao.x - 0.015, y: 0.01), PontoCorpo(x: juntas.mao.x + 0.05, y: 0.01)], 0.03, cor(.bracos))
    }

    func pranchaDeLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia.prancha(pose)
        corpoDeBrucos(juntas, pose)
        bracoDeLado(juntas)
    }

    /// Embaixo, o antebraço fica em pé: de cima, só se vê o braço. É o mesmo
    /// desenho do supino, sem o banco e com as pernas esticadas.
    func flexaoDeCima(_ pose: PoseGuia) {
        let juntas = CorpoGuia.supino(pose)
        func deCima(_ ponto: PontoCorpo, _ lado: Double = 1) -> PontoCorpo {
            PontoCorpo(x: lado * ponto.z, y: 0.66 - ponto.x)
        }
        let ombro = deCima(juntas.ombro).y, quadril = deCima(juntas.quadril).y
        for lado in [-1.0, 1.0] {
            linha([PontoCorpo(x: lado * 0.055, y: quadril), PontoCorpo(x: lado * 0.055, y: quadril - 0.25)], 0.08, corpo)
            linha([PontoCorpo(x: lado * 0.055, y: quadril - 0.25), PontoCorpo(x: lado * 0.055, y: quadril - 0.52)], 0.058, corpo)
        }
        troncoDeFrente(ombro: ombro, quadril: quadril)
        cabecaDeFrente(ombro: ombro)
        for lado in [-1.0, 1.0] {
            let mao = deCima(juntas.mao, lado)
            linha([deCima(juntas.inicioDoBraco, lado), deCima(juntas.cotovelo, lado)], 0.05, cor(.bracos))
            linha([mao, PontoCorpo(x: mao.x, y: mao.y + 0.045)], 0.055, corpo)
        }
    }
}
