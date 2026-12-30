import SwiftUI

/// O lápis do boneco: converte alturas da pessoa em pontos da tela e desenha as
/// partes que todos os movimentos usam.
struct GuideDrawing {
    let contexto: GraphicsContext
    let tamanho: CGSize
    let destaque: DicaGuia.Destaque

    let corpo = Theme.Colors.text
    let equipamento = Theme.Colors.borderStrong
    let foco = Theme.Colors.primary

    /// Pontos na tela por altura da pessoa.
    private let escala: Double

    init(contexto: GraphicsContext, tamanho: CGSize, cena: DicaGuia.Cena, destaque: DicaGuia.Destaque) {
        self.contexto = contexto
        self.tamanho = tamanho
        self.destaque = destaque
        // Quanto cada cena ocupa, em alturas da pessoa.
        let (largura, altura) = switch cena {
        case .agachamentoDeLado, .stiffDeLado: (0.78, 1.12)
        case .agachamentoDeFrente: (0.96, 1.12)
        case .supinoDeLado: (0.94, 0.8)
        case .supinoDeCima: (0.76, 0.98)
        case .puxadaDeLado, .puxadaDeCostas: (0.94, 1.12)
        }
        escala = min(tamanho.width / largura, tamanho.height / altura)
    }

    func cor(_ parte: DicaGuia.Destaque) -> Color { destaque == parte ? foco : corpo }

    // MARK: Formas

    func tela(_ ponto: PontoCorpo) -> CGPoint {
        CGPoint(x: tamanho.width / 2 + ponto.x * escala, y: tamanho.height - (ponto.y + 0.05) * escala)
    }

    func linha(_ pontos: [PontoCorpo], _ largura: Double, _ cor: Color) {
        var caminho = Path()
        caminho.addLines(pontos.map(tela))
        contexto.stroke(
            caminho, with: .color(cor), style: StrokeStyle(lineWidth: largura * escala, lineCap: .round, lineJoin: .round)
        )
    }

    func circulo(_ centro: PontoCorpo, _ raio: Double, _ cor: Color) {
        let meio = tela(centro), r = raio * escala
        contexto.fill(Path(ellipseIn: CGRect(x: meio.x - r, y: meio.y - r, width: r * 2, height: r * 2)), with: .color(cor))
    }

    /// - Parameter borda: arredonda os cantos e engorda a forma.
    func preencher(_ pontos: [PontoCorpo], _ cor: Color, borda: Double = 0.02) {
        var caminho = Path()
        caminho.addLines(pontos.map(tela))
        caminho.closeSubpath()
        contexto.fill(caminho, with: .color(cor))
        contexto.stroke(caminho, with: .color(cor), style: StrokeStyle(lineWidth: borda * escala, lineJoin: .round))
    }

    func chao() {
        linha([PontoCorpo(x: -0.42, y: -0.015), PontoCorpo(x: 0.42, y: -0.015)], 0.008, equipamento)
    }

    // MARK: Corpo de lado

    func pernaDeLado(_ juntas: CorpoGuia, ate dedos: PontoCorpo, calcanhar: PontoCorpo) {
        linha([calcanhar, dedos], 0.04, cor(.pes))
        linha([juntas.tornozelo, juntas.joelho], 0.06, corpo)
        linha([juntas.joelho, juntas.quadril], 0.085, cor(.pernas))
        circulo(juntas.quadril, 0.062, cor(.pernas))
    }

    func pernaEmPe(_ juntas: CorpoGuia) {
        pernaDeLado(juntas, ate: PontoCorpo(x: 0.115, y: 0.012), calcanhar: PontoCorpo(x: -0.045, y: 0.012))
    }

    func troncoDeLado(_ juntas: CorpoGuia, _ pose: PoseGuia) {
        let tronco = TroncoDeLado(
            quadril: juntas.quadril, ombro: juntas.ombro, inclinacao: juntas.inclinacao, pose: pose
        )
        preencher(tronco.contorno(0...1), corpo)
        if destaque == .peito { preencher(tronco.frente(0.5...0.97), foco) }
        if destaque == .coluna { linha(tronco.costas(0.04...0.96), 0.028, foco) }
    }

    /// - Parameter olhar: quanto a cabeça acompanha a inclinação do tronco.
    func cabecaDeLado(_ juntas: CorpoGuia, _ pose: PoseGuia, olhar: Double = 0.35) {
        let pescoco = juntas.ombro.andando(0.05, graus: juntas.inclinacao * (1 + olhar) / 2 + 35 * pose.curva)
        let cabeca = pescoco.andando(
            0.085, graus: juntas.inclinacao * olhar + 55 * pose.curva + 12 * (1 - pose.peito) * (olhar < 1 ? 1 : 0)
        )
        linha([juntas.ombro, pescoco], 0.05, corpo)
        circulo(cabeca, 0.068, corpo)
    }

    /// Um contorno separa o braço do tronco.
    func bracoDeLado(_ juntas: CorpoGuia) {
        let pontos = [juntas.ombro, juntas.cotovelo, juntas.mao]
        linha(pontos, 0.062, Theme.Colors.background)
        linha(pontos, 0.042, cor(.bracos))
    }

    // MARK: Corpo de frente ou de costas

    /// Vistos de frente, os lados do corpo ficam na largura da tela.
    func espelhado(_ ponto: PontoCorpo, _ lado: Double) -> PontoCorpo { PontoCorpo(x: lado * ponto.z, y: ponto.y) }

    func troncoDeFrente(ombro: Double, quadril: Double) {
        preencher([
            PontoCorpo(x: -0.1, y: ombro - 0.02), PontoCorpo(x: 0.1, y: ombro - 0.02),
            PontoCorpo(x: 0.06, y: quadril), PontoCorpo(x: -0.06, y: quadril),
        ], corpo, borda: 0.055)
    }

    func cabecaDeFrente(ombro: Double) {
        linha([PontoCorpo(x: 0, y: ombro), PontoCorpo(x: 0, y: ombro + 0.06)], 0.05, corpo)
        circulo(PontoCorpo(x: 0, y: ombro + 0.125), 0.068, corpo)
    }
}
