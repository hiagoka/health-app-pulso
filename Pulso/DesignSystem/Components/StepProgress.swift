import SwiftUI

/// Indicador de progresso por etapas, desenhado como uma linha de batimento
/// cardíaco: uma "onda" por etapa, preenchida na cor primária até a etapa
/// atual. `current` começa em 0.
struct StepProgress: View {
    let total: Int
    let current: Int

    var body: some View {
        GeometryReader { geometry in
            let line = PulseLine(beats: max(total, 1))
            ZStack(alignment: .leading) {
                line.stroke(Theme.Colors.border, style: strokeStyle)
                line.stroke(Theme.Colors.primary, style: strokeStyle)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: geometry.size.width * progress)
                    }
            }
        }
        .frame(height: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Etapa \(current + 1) de \(total)")
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
    }

    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(current + 1) / CGFloat(total)
    }
}

/// Uma "onda" (subida curta, pico duplo, descida) por batida, repetida ao
/// longo da largura disponível. Também usada na semana do plano.
struct PulseLine: Shape {
    let beats: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard beats > 0, rect.width > 0 else { return path }
        let segment = rect.width / CGFloat(beats)
        let midY = rect.midY
        path.move(to: CGPoint(x: 0, y: midY))
        for i in 0..<beats {
            let c = segment * (CGFloat(i) + 0.5)
            path.addLine(to: CGPoint(x: c - segment * 0.22, y: midY))
            path.addLine(to: CGPoint(x: c - segment * 0.12, y: midY - rect.height * 0.16))
            path.addLine(to: CGPoint(x: c - segment * 0.04, y: midY + rect.height * 0.46))
            path.addLine(to: CGPoint(x: c + segment * 0.04, y: midY - rect.height * 0.46))
            path.addLine(to: CGPoint(x: c + segment * 0.12, y: midY - rect.height * 0.08))
            path.addLine(to: CGPoint(x: c + segment * 0.22, y: midY))
        }
        path.addLine(to: CGPoint(x: rect.width, y: midY))
        return path
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        StepProgress(total: 4, current: 0)
        StepProgress(total: 4, current: 2)
        StepProgress(total: 4, current: 3)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
