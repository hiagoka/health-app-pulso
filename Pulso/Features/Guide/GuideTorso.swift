import Foundation

/// O tronco visto de lado: uma curva do quadril ao ombro com a largura do corpo
/// em volta, maior na altura do peito.
struct TroncoDeLado {
    let quadril: PontoCorpo
    let ombro: PontoCorpo
    let inclinacao: Double
    let pose: PoseGuia

    /// Um ponto do meio do tronco, com `s` de 0 (quadril) a 1 (ombro), deslocado
    /// para a frente do corpo.
    private func ponto(_ s: Double, _ frente: Double) -> PontoCorpo {
        // Nas costas arredondadas, o meio do tronco vai para trás.
        let controle = quadril.andando(CorpoGuia.tronco / 2, graus: inclinacao)
            .andando(0.16 * pose.curva, graus: inclinacao - 90)
        func curva(_ campo: KeyPath<PontoCorpo, Double>) -> Double {
            let a = quadril[keyPath: campo], b = controle[keyPath: campo], c = ombro[keyPath: campo]
            return (1 - s) * (1 - s) * a + 2 * s * (1 - s) * b + s * s * c
        }
        func direcao(_ campo: KeyPath<PontoCorpo, Double>) -> Double {
            let a = quadril[keyPath: campo], b = controle[keyPath: campo], c = ombro[keyPath: campo]
            return (1 - s) * (b - a) + s * (c - b)
        }
        let dx = direcao(\.x), dy = direcao(\.y), tamanho = max(hypot(dx, dy), 0.0001)
        return PontoCorpo(x: curva(\.x) + frente * dy / tamanho, y: curva(\.y) - frente * dx / tamanho)
    }

    private func larguraDaFrente(_ s: Double) -> Double {
        let altura = (s - 0.72) / 0.2
        return 0.042 + (0.008 + 0.036 * pose.peito) * exp(-altura * altura)
    }

    private func passos(_ trecho: ClosedRange<Double>) -> [Double] {
        (0...16).map { trecho.lowerBound + (trecho.upperBound - trecho.lowerBound) * Double($0) / 16 }
    }

    func costas(_ trecho: ClosedRange<Double>) -> [PontoCorpo] {
        passos(trecho).map { ponto($0, -0.034 - 0.012 * sin($0 * .pi)) }
    }

    func contorno(_ trecho: ClosedRange<Double>) -> [PontoCorpo] {
        passos(trecho).map { ponto($0, larguraDaFrente($0)) } + costas(trecho).reversed()
    }

    /// Só a metade da frente.
    func frente(_ trecho: ClosedRange<Double>) -> [PontoCorpo] {
        passos(trecho).map { ponto($0, larguraDaFrente($0)) } + passos(trecho).reversed().map { ponto($0, 0.012) }
    }
}
