import SwiftUI

/// Os dias de treino como linha de batimento: uma batida por dia de treino, e
/// a linha reta no descanso. Tocar numa posição muda a quantidade.
struct ProfileDaysCard: View {
    let dias: Int?
    let onEscolher: (Int) -> Void

    private var total: Int { dias ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ritmo")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text(total == 1 ? "1 dia por semana" : "\(total) dias por semana")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.text)
                    .contentTransition(.numericText())
            }
            HStack(spacing: 0) {
                ForEach(Array(OnboardingDraft.diasPermitidos), id: \.self, content: batida)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .animation(.snappy, value: dias)
        .sensoryFeedback(.selection, trigger: dias)
        .accessibilityElement()
        .accessibilityLabel("Dias por semana")
        .accessibilityValue(OnboardingDraft.diasDisplayName(total))
        .accessibilityAdjustableAction { direcao in
            let novo = total + (direcao == .increment ? 1 : -1)
            if OnboardingDraft.diasPermitidos.contains(novo) { onEscolher(novo) }
        }
    }

    private func batida(_ dia: Int) -> some View {
        let treina = dia <= total
        return Button { onEscolher(dia) } label: {
            VStack(spacing: Theme.Spacing.xs) {
                // Achatada, a batida vira a linha reta do descanso.
                PulseLine(beats: 1)
                    .scale(x: 1, y: treina ? 1 : 0)
                    .stroke(
                        treina ? Theme.Colors.primary : Theme.Colors.borderStrong,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                    )
                    .frame(height: 36)
                Text("\(dia)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(dia == total ? Theme.Colors.primaryText : Theme.Colors.textMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

#Preview {
    @Previewable @State var dias: Int? = 4
    ProfileDaysCard(dias: dias) { dias = $0 }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
