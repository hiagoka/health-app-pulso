import SwiftUI

/// Ícone do esforço: um rosto que passa do sorriso ao limite. É desenhado, e
/// não uma imagem por nota, para se transformar de um número para o outro.
struct EffortFace: View {
    /// De 0 (muito leve) a 1 (máximo), ou `nil` quando nada foi escolhido.
    let intensidade: Double?

    @ScaledMetric(relativeTo: .largeTitle) private var tamanho = 44.0

    var body: some View {
        let nivel = intensidade ?? 0.45
        ZStack {
            Circle()
                .fill(intensidade == nil ? Theme.Colors.borderStrong : Theme.Colors.primary)
            FaceFeatures(intensidade: nivel)
                .stroke(
                    intensidade == nil ? Theme.Colors.text : Theme.Colors.onPrimary,
                    style: StrokeStyle(lineWidth: tamanho * 0.07, lineCap: .round, lineJoin: .round)
                )
        }
        .frame(width: tamanho, height: tamanho)
        .overlay(alignment: .topTrailing) {
            gota(visivel: (intensidade ?? 0) > 0.4)
                .offset(x: tamanho * 0.16, y: tamanho * 0.02)
        }
        .overlay(alignment: .topLeading) {
            gota(visivel: (intensidade ?? 0) > 0.7)
                .offset(x: -tamanho * 0.16, y: tamanho * 0.12)
        }
        .accessibilityHidden(true)
    }

    private func gota(visivel: Bool) -> some View {
        Image(systemName: "drop.fill")
            .font(.system(size: tamanho * 0.3))
            .foregroundStyle(Theme.Colors.text)
            .scaleEffect(visivel ? 1 : 0.01, anchor: .top)
            .opacity(visivel ? 1 : 0)
    }
}

/// Olhos, sobrancelhas e boca, em função da intensidade.
private struct FaceFeatures: Shape {
    var intensidade: Double

    var animatableData: Double {
        get { intensidade }
        set { intensidade = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let lado = min(rect.width, rect.height)
        func ponto(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: rect.midX + x * lado, y: rect.midY + y * lado)
        }
        /// Quanto da faixa já passou, de 0 a 1.
        func avanco(de inicio: Double, ate fim: Double) -> Double {
            min(1, max(0, (intensidade - inicio) / (fim - inicio)))
        }

        var path = Path()
        let aperto = avanco(de: 0.55, ate: 0.85)
        let sobrancelha = avanco(de: 0.7, ate: 0.95)
        let boca = 0.17 - 0.3 * avanco(de: 0, ate: 0.85)
        let abertura = avanco(de: 0.8, ate: 1)

        for lado in [-1.0, 1.0] {
            // Abertos são um traço; apertados viram "> <".
            path.move(to: ponto(lado * (0.17 + 0.07 * aperto), -0.13))
            path.addLine(to: ponto(lado * (0.17 - 0.05 * aperto), -0.07))
            path.addLine(to: ponto(lado * (0.17 + 0.07 * aperto), -0.01))

            if sobrancelha > 0.05 {
                path.move(to: ponto(lado * (0.17 + 0.1 * sobrancelha), -0.27))
                path.addLine(to: ponto(lado * (0.17 - 0.07 * sobrancelha), -0.27 + 0.07 * sobrancelha))
            }
        }

        let canto = 0.2 - boca * 0.4
        path.move(to: ponto(-0.19, canto))
        path.addQuadCurve(to: ponto(0.19, canto), control: ponto(0, canto + boca * 1.3))
        if abertura > 0.05 {
            path.addQuadCurve(to: ponto(-0.19, canto), control: ponto(0, canto + boca * 1.3 + 0.32 * abertura))
            path.closeSubpath()
        }
        return path
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        EffortFace(intensidade: nil)
        ForEach([1...5, 6...10], id: \.self) { notas in
            HStack(spacing: Theme.Spacing.lg) {
                ForEach(notas, id: \.self) { EffortFace(intensidade: EffortLevel(rpe: $0).intensidade) }
            }
        }
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
