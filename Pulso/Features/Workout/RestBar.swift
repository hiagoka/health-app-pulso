import SwiftUI

/// Descanso entre séries, fixo no rodapé: o tempo que falta, a linha de
/// batimento enchendo e o atalho para pular.
struct RestBar: View {
    let restante: Int
    let total: Int
    let onPular: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Descanso")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text(TimeInterval(restante).cronometroDisplay)
                    .font(Theme.Typography.title2)
                    .monospacedDigit()
                    .foregroundStyle(Theme.Colors.success)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityElement(children: .combine)

            linha
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .accessibilityHidden(true)

            Button(action: onPular) {
                Text("Pular")
                    .font(Theme.Typography.label)
                    .foregroundStyle(Theme.Colors.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, Theme.Spacing.md)
                    .frame(minHeight: 48)
                    .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Pular descanso")
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.sm + Theme.Spacing.xs)
        .background(Theme.Colors.surface)
    }

    private var linha: some View {
        GeometryReader { geometry in
            let estilo = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            PulseLine(beats: 2)
                .stroke(Theme.Colors.borderStrong, style: estilo)
            PulseLine(beats: 2)
                .stroke(Theme.Colors.successFill, style: estilo)
                .mask(alignment: .leading) {
                    Rectangle().frame(width: geometry.size.width * progresso)
                }
        }
    }

    /// O descanso pode vir de um exercício anterior, com total diferente.
    private var progresso: Double {
        min(1, max(0, 1 - Double(restante) / Double(max(total, 1))))
    }
}

#Preview {
    VStack {
        RestBar(restante: 80, total: 90, onPular: {})
        RestBar(restante: 25, total: 90, onPular: {})
    }
}
