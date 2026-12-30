import SwiftUI

/// O boneco que mostra o movimento, desenhado a partir das juntas da pose.
struct GuideFigure: View {
    let pose: PoseGuia
    let vista: DicaGuia.Vista
    let destaque: DicaGuia.Destaque

    var body: some View {
        Canvas { contexto, tamanho in
            let desenho = Desenho(contexto: contexto, tamanho: tamanho, vista: vista, destaque: destaque)
            desenho.chao()
            switch vista {
            case .lado: desenho.deLado(pose)
            case .frente: desenho.deFrente(pose)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct Desenho {
    let contexto: GraphicsContext
    let tamanho: CGSize
    let destaque: DicaGuia.Destaque

    private let corpo = Theme.Colors.text
    private let equipamento = Theme.Colors.borderStrong
    private let foco = Theme.Colors.primary

    /// Pontos na tela por altura da pessoa.
    private let escala: Double

    init(contexto: GraphicsContext, tamanho: CGSize, vista: DicaGuia.Vista, destaque: DicaGuia.Destaque) {
        self.contexto = contexto
        self.tamanho = tamanho
        // De frente, a barra ocupa mais largura.
        escala = min(tamanho.width / (vista == .frente ? 0.96 : 0.78), tamanho.height / 1.12)
        self.destaque = destaque
    }

    private func tela(_ ponto: PontoCorpo) -> CGPoint {
        CGPoint(x: tamanho.width / 2 + ponto.x * escala, y: tamanho.height - (ponto.y + 0.05) * escala)
    }

    private func cor(_ parte: DicaGuia.Destaque) -> Color { destaque == parte ? foco : corpo }

    private func linha(_ pontos: [PontoCorpo], _ largura: Double, _ cor: Color) {
        var caminho = Path()
        caminho.addLines(pontos.map(tela))
        contexto.stroke(
            caminho, with: .color(cor), style: StrokeStyle(lineWidth: largura * escala, lineCap: .round, lineJoin: .round)
        )
    }

    private func circulo(_ centro: PontoCorpo, _ raio: Double, _ cor: Color) {
        let meio = tela(centro), r = raio * escala
        contexto.fill(Path(ellipseIn: CGRect(x: meio.x - r, y: meio.y - r, width: r * 2, height: r * 2)), with: .color(cor))
    }

    private func preencher(_ pontos: [PontoCorpo], _ cor: Color) {
        var caminho = Path()
        caminho.addLines(pontos.map(tela))
        caminho.closeSubpath()
        contexto.fill(caminho, with: .color(cor))
        contexto.stroke(caminho, with: .color(cor), style: StrokeStyle(lineWidth: 0.02 * escala, lineJoin: .round))
    }

    func chao() {
        linha([PontoCorpo(x: -0.42, y: -0.015), PontoCorpo(x: 0.42, y: -0.015)], 0.008, equipamento)
    }

    // MARK: De lado

    func deLado(_ pose: PoseGuia) {
        let juntas = CorpoGuia(pose)
        let caido = 1 - pose.peito
        // O ombro caído vem para a frente e para baixo.
        let ombro = juntas.ombro.andando(0.035 * caido, graus: juntas.inclinacao + 110)
        let barra = ombro.andando(0.075, graus: juntas.inclinacao - 80)
        let pescoco = ombro.andando(0.05, graus: juntas.inclinacao * 0.7 + 35 * pose.curva)
        let cabeca = pescoco.andando(0.085, graus: juntas.inclinacao * 0.35 + 55 * pose.curva + 12 * caido)

        // A anilha fica atrás de tudo.
        circulo(barra, 0.13, equipamento.opacity(0.55))

        linha([PontoCorpo(x: -0.045, y: 0.012), PontoCorpo(x: 0.115, y: 0.012)], 0.04, cor(.pes))
        linha([juntas.tornozelo, juntas.joelho], 0.06, corpo)
        linha([juntas.joelho, juntas.quadril], 0.085, cor(.pernas))
        circulo(juntas.quadril, 0.062, cor(.pernas))

        let tronco = TroncoDeLado(quadril: juntas.quadril, ombro: ombro, inclinacao: juntas.inclinacao, pose: pose)
        preencher(tronco.contorno(0...1), corpo)
        if destaque == .peito { preencher(tronco.frente(0.5...0.97), foco) }
        if destaque == .coluna { linha(tronco.costas(0.04...0.96), 0.028, foco) }

        linha([ombro, pescoco], 0.05, corpo)
        circulo(cabeca, 0.068, corpo)

        // O braço segura a barra: um contorno o separa do tronco.
        let cotovelo = ombro.andando(0.15, graus: juntas.inclinacao - 158)
        linha([ombro, cotovelo, barra], 0.062, Theme.Colors.background)
        linha([ombro, cotovelo, barra], 0.042, corpo)
        circulo(barra, 0.022, equipamento)
    }

    // MARK: De frente

    func deFrente(_ pose: PoseGuia) {
        let juntas = CorpoGuia(pose)
        let alturaOmbro = juntas.ombro.y
        let barra = alturaOmbro + 0.03
        let pe = 0.045 + 0.09 * pose.pes
        // Em pé, o joelho fica entre o quadril e o pé. Embaixo, abre com o pé.
        let joelhoAberto = 0.065 + (pe - 0.065) * 0.6 + 0.05 * pose.descida
        let joelho = joelhoAberto + (0.035 - joelhoAberto) * (1 - pose.joelhos)

        linha([PontoCorpo(x: -0.44, y: barra), PontoCorpo(x: 0.44, y: barra)], 0.02, equipamento)
        for lado in [-1.0, 1.0] {
            func ponto(_ x: Double, _ y: Double) -> PontoCorpo { PontoCorpo(x: lado * x, y: y) }
            linha([ponto(0.4, barra - 0.11), ponto(0.4, barra + 0.11)], 0.04, equipamento)

            linha([ponto(pe, 0.015), ponto(pe + 0.03, 0.008)], 0.05, cor(.pes))
            linha([ponto(pe, 0.04), ponto(joelho, juntas.joelho.y)], 0.058, corpo)
            linha([ponto(joelho, juntas.joelho.y), ponto(0.06, juntas.quadril.y)], 0.08, cor(.pernas))
            if destaque == .joelhos { circulo(ponto(joelho, juntas.joelho.y), 0.05, foco) }

            linha([ponto(0.105, alturaOmbro - 0.01), ponto(0.2, alturaOmbro - 0.1), ponto(0.2, barra)], 0.045, corpo)
            circulo(ponto(0.2, barra), 0.03, corpo)
        }

        var tronco = Path()
        tronco.addLines([
            PontoCorpo(x: -0.1, y: alturaOmbro - 0.02), PontoCorpo(x: 0.1, y: alturaOmbro - 0.02),
            PontoCorpo(x: 0.06, y: juntas.quadril.y), PontoCorpo(x: -0.06, y: juntas.quadril.y),
        ].map(tela))
        tronco.closeSubpath()
        contexto.fill(tronco, with: .color(corpo))
        contexto.stroke(tronco, with: .color(corpo), style: StrokeStyle(lineWidth: 0.055 * escala, lineJoin: .round))

        linha([PontoCorpo(x: 0, y: alturaOmbro), PontoCorpo(x: 0, y: alturaOmbro + 0.06)], 0.05, corpo)
        circulo(PontoCorpo(x: 0, y: alturaOmbro + 0.125), 0.068, corpo)
    }
}

/// O tronco visto de lado: uma curva do quadril ao ombro com a largura do corpo
/// em volta, maior na altura do peito.
private struct TroncoDeLado {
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

#Preview {
    VStack {
        ForEach(0..<6) { indice in
            let dica = GuiaExercicio.agachamento.dicas[indice]
            HStack {
                GuideFigure(pose: dica.de, vista: dica.vista, destaque: dica.destaque)
                GuideFigure(pose: dica.para, vista: dica.vista, destaque: dica.destaque)
            }
        }
    }
    .background(Theme.Colors.background)
}
