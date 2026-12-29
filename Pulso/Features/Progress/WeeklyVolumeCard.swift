import SwiftUI

/// Quanto foi levantado em cada semana, como batimento: uma batida por semana,
/// mais alta quanto maior o peso, com a atual em destaque. Semana parada é
/// linha reta.
struct WeeklyVolumeCard: View {
    let semanas: [PontoSemanal]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var desenhada = false

    private static let altura: CGFloat = 110
    /// Tempo que a linha leva para atravessar uma semana.
    private static let passo = 0.12
    private var maior: Double { max(1, semanas.map(\.volumeKg).max() ?? 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("PESO LEVANTADO NA SEMANA")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text((semanas.last?.volumeKg ?? 0).volumeDisplay)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: 0) {
                ForEach(Array(semanas.enumerated()), id: \.element.id) { indice, semana in
                    batida(semana, indice: indice)
                }
            }
            .frame(height: Self.altura)
            // O cartão nasce abaixo da dobra: só desenha quando a rolagem chega.
            .onGeometryChange(for: Bool.self) { proxy in
                let tela = proxy.bounds(of: .scrollView(axis: .vertical))?.maxY ?? .infinity
                return proxy.size.height > 0 && proxy.size.height / 2 < tela
            } action: { visivel in
                if visivel { desenhada = true }
            }

            HStack {
                if let primeira = semanas.first {
                    Text(primeira.inicioSemana, format: .dateTime.day().month(.abbreviated))
                }
                Spacer()
                Text("esta semana")
            }
            .font(Theme.Typography.subheadline)
            .foregroundStyle(Theme.Colors.textMuted)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func batida(_ semana: PontoSemanal, indice: Int) -> some View {
        let atual = indice == semanas.count - 1
        return VolumeBeat(forca: semana.volumeKg / maior)
            .trim(from: 0, to: desenhada || reduceMotion ? 1 : 0)
            .stroke(
                atual ? Theme.Colors.primary : Theme.Colors.borderStrong,
                style: StrokeStyle(lineWidth: atual ? 4 : 3, lineCap: .round, lineJoin: .round)
            )
            // Uma semana começa onde a anterior termina, como uma linha só.
            .animation(
                reduceMotion ? nil : .linear(duration: atual ? 0.5 : Self.passo).delay(0.2 + Double(indice) * Self.passo),
                value: desenhada
            )
            // A atual por cima, na emenda com a anterior.
            .zIndex(atual ? 1 : 0)
            .accessibilityElement()
            .accessibilityLabel(Text("Semana de \(semana.inicioSemana, format: .dateTime.day().month(.wide))"))
            .accessibilityValue(semana.volumeKg.volumeDisplay)
    }
}

/// Uma batida com a altura proporcional à força (0 a 1); com zero, reta.
private struct VolumeBeat: Shape {
    let forca: Double

    /// Treinou pouco ainda é uma batida que dá para ver.
    private static let minima = 0.12
    /// Partes da altura acima e abaixo da linha de base.
    private static let subida = 0.76
    private static let descida = 0.18

    func path(in rect: CGRect) -> Path {
        let base = rect.minY + rect.height * 0.8
        func ponto(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.minX + rect.width * x, y: y) }

        var path = Path()
        path.move(to: ponto(0, base))
        if forca > 0 {
            let altura = rect.height * max(Self.minima, min(1, forca))
            path.addLine(to: ponto(0.25, base))
            path.addLine(to: ponto(0.45, base - altura * Self.subida))
            path.addLine(to: ponto(0.65, base + altura * Self.descida))
            path.addLine(to: ponto(0.8, base))
        }
        path.addLine(to: ponto(1, base))
        return path
    }
}

#Preview {
    WeeklyVolumeCard(semanas: [0, 1_200, 1_900, 300, 0, 2_900, 3_900, 3_510].enumerated().map { i, volume in
        PontoSemanal(inicioSemana: .now.addingTimeInterval(Double(i - 7) * 604_800), volumeKg: volume, treinos: 2)
    })
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
