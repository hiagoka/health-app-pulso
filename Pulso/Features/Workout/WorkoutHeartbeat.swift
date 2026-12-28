import SwiftUI

/// O treino como a tela de um monitor cardíaco: um traço próprio de cada
/// treino (ver `HeartbeatPattern`), com um ponto na ponta.
struct WorkoutHeartbeat: View {
    let desenho: HeartbeatPattern
    /// Quanto do traço já foi desenhado, de 0 a 1.
    var progresso: Double = 1

    private static let espessura: CGFloat = 4.5
    private static let ponto: CGFloat = 15

    var body: some View {
        let linha = HeartbeatLine(batidas: desenho.batidas)
        ZStack {
            HeartbeatGrid()
                .stroke(Theme.Colors.onPrimary.opacity(0.09), lineWidth: 1)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.3),
                            .init(color: .black, location: 0.7),
                            .init(color: .clear, location: 1),
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                }
            Group {
                linha
                    .trim(from: 0, to: progresso)
                    .stroke(
                        // Surge da esquerda, como o rastro de um monitor.
                        LinearGradient(
                            colors: [Theme.Colors.onPrimary.opacity(0), Theme.Colors.onPrimary],
                            startPoint: .leading, endPoint: UnitPoint(x: 0.14, y: 0.5)
                        ),
                        style: StrokeStyle(lineWidth: Self.espessura, lineCap: .round, lineJoin: .round)
                    )
                HeartbeatTip(linha: linha, raio: Self.ponto, progresso: progresso)
                    .fill(Theme.Colors.onPrimary.opacity(0.16))
                HeartbeatTip(linha: linha, raio: Self.ponto / 2, progresso: progresso)
                    .fill(Theme.Colors.onPrimary)
            }
            .padding(.vertical, Theme.Spacing.xs)
            .padding(.trailing, Theme.Spacing.lg + Self.ponto)
        }
        .accessibilityHidden(true)
    }
}

/// A curva, com as cinco ondas de um eletrocardiograma somadas em cada batida.
private struct HeartbeatLine: Shape {
    let batidas: [HeartbeatPattern.Batida]

    /// Parte da altura acima da linha de base; o resto é a descida do pico.
    private static let acimaDaBase = 0.8
    /// Tamanho de uma batida: largura em relação à linha, altura em relação à
    /// largura.
    private static let larguraBatida: CGFloat = 0.3
    private static let proporcao: CGFloat = 1.7
    /// Linha reta entre a última batida e o ponto.
    private static let respiro: CGFloat = 20

    func path(in rect: CGRect) -> Path {
        let comprimento = rect.width - Self.respiro
        let largura = comprimento * Self.larguraBatida
        let altura = min(rect.height, largura * Self.proporcao)
        let base = rect.midY + altura * (Self.acimaDaBase - 0.5)

        func y(_ x: CGFloat) -> CGFloat {
            let soma = batidas.reduce(0.0) { soma, batida in
                let distancia = (x - rect.minX - comprimento * batida.centro) / largura
                return soma + Self.altura(batida, em: distancia)
            }
            return base - soma * altura * Self.acimaDaBase
        }

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: y(rect.minX)))
        for x in stride(from: rect.minX + 0.5, through: rect.maxX, by: 0.5) {
            path.addLine(to: CGPoint(x: x, y: y(x)))
        }
        return path
    }

    /// Altura da batida a uma distância do pico, em larguras de batida.
    private static func altura(_ batida: HeartbeatPattern.Batida, em distancia: Double) -> Double {
        func onda(_ altura: Double, _ centro: Double, _ largura: Double) -> Double {
            let desvio = (distancia - centro) / largura
            return altura * exp(-desvio * desvio / 2)
        }
        return onda(batida.antes, -0.27, 0.045)
            + onda(-0.1, -0.065, 0.016)
            + onda(batida.pico, 0, 0.021)
            + onda(-batida.descida, 0.06, 0.02)
            + onda(batida.depois, 0.3, batida.larguraDepois)
    }
}

/// O ponto que acompanha a ponta do traço enquanto ele se desenha.
private struct HeartbeatTip: Shape {
    let linha: HeartbeatLine
    let raio: CGFloat
    var progresso: Double

    var animatableData: Double {
        get { progresso }
        set { progresso = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard progresso > 0,
              let ponta = linha.path(in: rect).trimmedPath(from: 0, to: progresso).currentPoint
        else { return Path() }
        return Path(ellipseIn: CGRect(x: ponta.x - raio, y: ponta.y - raio, width: raio * 2, height: raio * 2))
    }
}

/// O quadriculado do papel de eletrocardiograma.
private struct HeartbeatGrid: Shape {
    private static let lado: CGFloat = 18

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in stride(from: rect.minX, through: rect.maxX, by: Self.lado) {
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        for y in stride(from: rect.minY, through: rect.maxY, by: Self.lado) {
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        ForEach(["a", "b", "c", "d"], id: \.self) { semente in
            WorkoutHeartbeat(desenho: HeartbeatPattern(intensidades: [1, 0.6, 0.8, 0.4], semente: semente))
                .frame(height: 160)
        }
    }
    .background(Theme.Colors.primary)
}
