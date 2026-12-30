import SwiftUI

/// A semana como linha de batimento, um dia em cada posição: uma batida nos dias
/// de treino e a linha reta no descanso. Tocar em um dia só mostra o que há nele.
struct WeekPulse: View {
    let organizacao: OrganizacaoSemana
    /// `nil` quando nenhum dia está aberto embaixo.
    let selecionado: Date?
    let onSelecionar: (Date) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progresso: CGFloat = 0

    private var calendario: CalendarioSemana { organizacao.calendario }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(calendario.dias.enumerated()), id: \.element) { indice, data in
                Button { onSelecionar(data) } label: { batida(data, indice: indice) }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(calendario.diasAte(data) == 0
                        ? String(localized: "\(calendario.diaSemana(data).nome), hoje")
                        : calendario.diaSemana(data).nome)
                    .accessibilityValue(situacao(data))
                    .accessibilityAddTraits(data == selecionado ? [.isButton, .isSelected] : .isButton)
            }
        }
        .animation(.snappy, value: organizacao)
        .animation(.snappy, value: selecionado)
        .sensoryFeedback(.selection, trigger: selecionado)
        .sensoryFeedback(.success, trigger: calendario.feitos.count) { antes, depois in depois > antes }
        .onAppear { progresso = 1 }
    }

    private func batida(_ data: Date, indice: Int) -> some View {
        let feito = calendario.treinou(em: data)
        let bate = feito || calendario.ehDeTreino(data) || organizacao.treino(em: data) != nil
        return VStack(spacing: Theme.Spacing.xs) {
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
            Text(calendario.diaSemana(data).curto)
                .font(Theme.Typography.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(
                    data == selecionado ? Theme.Colors.textOnDark : bate ? Theme.Colors.primaryText : Theme.Colors.textMuted
                )
                .padding(.vertical, Theme.Spacing.xs)
                .frame(maxWidth: .infinity)
                .background(data == selecionado ? Theme.Colors.onPrimary : .clear, in: Capsule())
                .padding(.horizontal, 3)
            Image(systemName: feito ? "checkmark" : "circle.fill")
                .font(.system(size: feito ? 11 : 5, weight: .heavy))
                .foregroundStyle(feito ? Theme.Colors.success : Theme.Colors.text)
                .opacity(feito || calendario.diasAte(data) == 0 ? 1 : 0)
                .frame(height: 12)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    /// O dia que passou sem treino fica apagado, sem cobrar.
    private func cor(_ data: Date, bate: Bool, feito: Bool) -> Color {
        if feito { return Theme.Colors.successFill }
        return bate && calendario.diasAte(data) >= 0 ? Theme.Colors.primary : Theme.Colors.borderStrong
    }

    private func situacao(_ data: Date) -> String {
        if calendario.treinou(em: data) { return String(localized: "Treino feito") }
        if let treino = organizacao.treino(em: data) { return treino.foco }
        return calendario.ehDeTreino(data) ? String(localized: "Dia de treino") : String(localized: "Descanso")
    }
}

#Preview {
    @Previewable @State var selecionado: Date?
    WeekPulse(organizacao: .exemplo, selecionado: selecionado) { selecionado = $0 }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
