import SwiftUI

/// A semana como linha de batimento, um dia em cada posição: uma batida nos dias
/// de treino e a linha reta no descanso. Só mostra; quem muda é a lista.
struct WeekPulse: View {
    let agenda: AgendaSemana

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progresso: CGFloat = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(agenda.dias.enumerated()), id: \.element) { indice, data in batida(data, indice: indice) }
        }
        .animation(.snappy, value: agenda)
        .sensoryFeedback(.success, trigger: agenda.feitos.count) { antes, depois in depois > antes }
        .onAppear { progresso = 1 }
        // A lista diz o mesmo, por extenso.
        .accessibilityHidden(true)
    }

    private func batida(_ data: Date, indice: Int) -> some View {
        let feito = !agenda.feitos(em: data).isEmpty
        let treina = agenda.treino(em: data) != nil
        let hoje = data == agenda.hoje
        return VStack(spacing: Theme.Spacing.xs) {
            // Achatada, a batida vira a linha reta do descanso.
            PulseLine(beats: 1)
                .scale(x: 1, y: feito || treina ? 1 : 0)
                .trim(from: 0, to: reduceMotion ? 1 : progresso)
                .stroke(
                    feito ? Theme.Colors.successFill : treina ? Theme.Colors.primary : Theme.Colors.borderStrong,
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
                .animation(.linear(duration: 0.2).delay(0.15 + Double(indice) * 0.18), value: progresso)
                .frame(height: 36)
            Text(agenda.diaSemana(data).curto)
                .font(Theme.Typography.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(hoje ? Theme.Colors.textOnDark : Theme.Colors.textMuted)
                .padding(.vertical, Theme.Spacing.xs)
                .frame(maxWidth: .infinity)
                .background(hoje ? Theme.Colors.onPrimary : .clear, in: Capsule())
                .padding(.horizontal, 3)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    WeekPulse(agenda: .exemplo())
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
