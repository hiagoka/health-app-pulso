import SwiftUI

/// Progresso da semana como linha de batimento: uma batida por treino, verde
/// quando feito, na cor primária quando é o próximo.
struct WeekPulse: View {
    let dias: [Int]
    let semana: SemanaTreinos

    var body: some View {
        HStack(spacing: 0) {
            ForEach(dias, id: \.self) { dia in
                VStack(spacing: Theme.Spacing.xs) {
                    PulseLine(beats: 1)
                        .stroke(linha(dia), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .frame(height: 36)
                    rotulo(dia)
                        .frame(height: 16)
                }
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func rotulo(_ dia: Int) -> some View {
        if semana.diasConcluidos.contains(dia) {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Theme.Colors.success)
        } else {
            Text("\(dia)")
                .font(Theme.Typography.caption)
                .foregroundStyle(dia == semana.proximoDia ? Theme.Colors.primaryText : Theme.Colors.textMuted)
        }
    }

    private func linha(_ dia: Int) -> Color {
        if semana.diasConcluidos.contains(dia) { return Theme.Colors.successFill }
        return dia == semana.proximoDia ? Theme.Colors.primary : Theme.Colors.borderStrong
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        WeekPulse(dias: [1], semana: SemanaTreinos(diasConcluidos: [], diaEmAndamento: nil, proximoDia: 1))
        WeekPulse(dias: [1, 2, 3], semana: SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2))
        WeekPulse(dias: Array(1...7), semana: SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: 4))
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
