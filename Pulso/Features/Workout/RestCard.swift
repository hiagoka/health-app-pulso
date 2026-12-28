import SwiftUI

/// Descanso entre séries, no lugar do cartão da série: o tempo que falta e a
/// linha de batimento, que vai acalmando até a hora de voltar.
struct RestCard: View {
    let terminaEm: Date
    let total: Int
    /// Ex.: "Depois: série 3 de Supino reto".
    let proxima: String
    let onPular: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let restante = max(0, terminaEm.timeIntervalSince(context.date).rounded(.up))
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Text(restante.cronometroDisplay)
                        .font(Theme.Typography.timer)
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .accessibilityLabel("Descanso, \(Int(restante)) segundos")
                    linha
                        .scaleEffect(y: calma(restante))
                }
                .animation(.smooth, value: restante)
            }

            Text(proxima)
                .font(Theme.Typography.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            PrimaryButton(title: "Já estou pronto", variant: .onPrimary, action: onPular)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.successFill, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private var linha: some View {
        PulseLine(beats: 1)
            .stroke(
                Theme.Colors.onPrimary.opacity(0.2),
                style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            )
            .overlay { PulseTrace(color: Theme.Colors.onPrimary, lineWidth: 4) }
            .frame(height: 64)
            .accessibilityHidden(true)
    }

    /// Altura da batida: inteira no começo do descanso, quase plana no fim.
    private func calma(_ restante: TimeInterval) -> Double {
        0.25 + 0.75 * min(1, restante / Double(max(total, 1)))
    }
}

#Preview {
    VStack {
        RestCard(terminaEm: .now + 90, total: 90, proxima: "Depois: série 3 de Supino reto", onPular: {})
        RestCard(terminaEm: .now + 12, total: 90, proxima: "Depois: Tríceps corda", onPular: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
