import SwiftUI

/// Descanso entre séries, no lugar do cartão da série: o tempo que falta e
/// o que vem depois.
struct RestCard: View {
    let terminaEm: Date
    /// Nome do exercício da próxima série.
    let proximo: String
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

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Próximo:")
                    .font(Theme.Typography.subheadline)
                Text(proximo)
                    .font(Theme.Typography.title3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            PrimaryButton(title: "Já estou pronto", variant: .onPrimary, action: onPular)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.successFill)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.successFill)
    }
}

#Preview {
    VStack {
        RestCard(terminaEm: .now + 90, proximo: "Remada com triângulo", onPular: {})
        RestCard(terminaEm: .now + 12, proximo: "Desenvolvimento com halteres em pé", onPular: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
