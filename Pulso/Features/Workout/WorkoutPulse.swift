import SwiftUI

/// Progresso do treino como linha de batimento: uma batida por exercício, que
/// se pinta a cada série e fica verde quando o exercício termina. No descanso
/// a linha acalma.
struct WorkoutPulse: View {
    /// Fração feita de cada exercício, de 0 a 1.
    let fracoes: [Double]
    var descansando = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(fracoes.enumerated()), id: \.offset) { _, fracao in
                ZStack {
                    batida(ate: 1, cor: Theme.Colors.borderStrong)
                    batida(ate: fracao, cor: fracao >= 1 ? Theme.Colors.successFill : Theme.Colors.primary)
                        // Sem isto, a ponta redonda deixa um ponto no zero.
                        .opacity(fracao > 0 ? 1 : 0)
                }
            }
        }
        .animation(.smooth(duration: 0.6), value: fracoes)
        // Muda a altura, e não a escala, para a linha não afinar.
        .frame(height: descansando && !reduceMotion ? 12 : 36)
        .animation(descansando ? .easeOut(duration: 4) : .bouncy, value: descansando)
        .frame(height: 36)
        .accessibilityHidden(true)
    }

    private func batida(ate fim: Double, cor: Color) -> some View {
        PulseLine(beats: 1)
            .trim(from: 0, to: fim)
            .stroke(cor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        WorkoutPulse(fracoes: [0.5])
        WorkoutPulse(fracoes: [1, 0.5, 0])
        WorkoutPulse(fracoes: [1, 0.5, 0], descansando: true)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
