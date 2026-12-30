import SwiftUI

/// A semana como linha de batimento, um dia em cada posição: uma batida nos dias
/// de treino e a linha reta no descanso. Tocar em um dia marca ou desmarca.
struct WeekPulse: View {
    let calendario: CalendarioSemana
    /// Com um treino aberto, hoje tem batida mesmo sem estar marcado.
    var emAndamento = false
    var onMarcar: (DiaSemana) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progresso: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(spacing: 0) {
                ForEach(Array(calendario.dias.enumerated()), id: \.element) { indice, data in
                    batida(data, indice: indice)
                }
            }
            if calendario.diasDeTreino.isEmpty {
                Text("Toque nos dias em que você treina.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .transition(.opacity)
            }
        }
        .animation(.snappy, value: calendario)
        .sensoryFeedback(.selection, trigger: calendario.diasDeTreino)
        .sensoryFeedback(.success, trigger: calendario.feitos.count) { antes, depois in depois > antes }
        .onAppear { progresso = 1 }
    }

    private func batida(_ data: Date, indice: Int) -> some View {
        let dia = calendario.diaSemana(data)
        let marcado = calendario.diasDeTreino.contains(dia)
        let feito = calendario.treinou(em: data)
        let hoje = calendario.diasAte(data) == 0
        let bate = marcado || feito || (hoje && emAndamento)
        return Button { onMarcar(dia) } label: {
            VStack(spacing: Theme.Spacing.xs) {
                // Achatada, a batida vira a linha reta do descanso.
                PulseLine(beats: 1)
                    .scale(x: 1, y: bate ? 1 : 0)
                    .trim(from: 0, to: reduceMotion ? 1 : progresso)
                    .stroke(
                        cor(data, bate: bate, feito: feito),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                    )
                    .animation(.linear(duration: 0.2).delay(0.15 + Double(indice) * 0.18), value: progresso)
                    .frame(height: 36)
                Text(dia.curto)
                    .font(Theme.Typography.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(marcado ? Theme.Colors.primaryText : Theme.Colors.textMuted)
                Image(systemName: feito ? "checkmark" : "circle.fill")
                    .font(.system(size: feito ? 11 : 5, weight: .heavy))
                    .foregroundStyle(feito ? Theme.Colors.success : Theme.Colors.text)
                    .opacity(feito || hoje ? 1 : 0)
                    .frame(height: 12)
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(marcado ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(hoje ? String(localized: "\(dia.nome), hoje") : dia.nome)
        .accessibilityValue(feito
            ? String(localized: "Treino feito")
            : marcado ? String(localized: "Dia de treino") : String(localized: "Descanso"))
        .accessibilityHint(marcado ? "Desmarca o dia" : "Marca como dia de treino")
    }

    /// O dia que passou sem treino fica apagado, sem cobrar.
    private func cor(_ data: Date, bate: Bool, feito: Bool) -> Color {
        if feito { return Theme.Colors.successFill }
        return bate && calendario.diasAte(data) >= 0 ? Theme.Colors.primary : Theme.Colors.borderStrong
    }
}

#Preview {
    @Previewable @State var dias: Set<DiaSemana> = []
    WeekPulse(calendario: CalendarioSemana(
        plano: .exemplo, semana: SemanaTreinos(plano: .exemplo, sessoes: []), sessoes: [], diasDeTreino: dias
    )) { dias.formSymmetricDifference([$0]) }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
