import SwiftUI

/// Descanso entre séries, no lugar do cartão da série: o tempo que falta e
/// o que vem depois.
struct RestCard: View {
    let terminaEm: Date
    /// Ex.: "Depois: série 3 de Supino reto".
    let proxima: String
    let onPular: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let restante = max(0, terminaEm.timeIntervalSince(context.date).rounded(.up))
                Text(restante.cronometroDisplay)
                    .font(Theme.Typography.timer)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel("Descanso, \(Int(restante)) segundos")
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
}

#Preview {
    VStack {
        RestCard(terminaEm: .now + 90, proxima: "Depois: série 3 de Supino reto", onPular: {})
        RestCard(terminaEm: .now + 12, proxima: "Depois: Tríceps corda", onPular: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
