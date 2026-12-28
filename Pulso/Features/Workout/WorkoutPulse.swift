import SwiftUI

/// Progresso do treino como linha de batimento: uma batida por exercício,
/// verde quando feito, na cor primária quando é o atual.
struct WorkoutPulse: View {
    let status: [ExercicioExecucaoStatus]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(status.enumerated()), id: \.offset) { _, status in
                PulseLine(beats: 1)
                    .stroke(cor(status), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(height: 36)
        .accessibilityHidden(true)
    }

    private func cor(_ status: ExercicioExecucaoStatus) -> Color {
        switch status {
        case .concluido: Theme.Colors.successFill
        case .atual: Theme.Colors.primary
        case .pendente: Theme.Colors.borderStrong
        }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        WorkoutPulse(status: [.atual])
        WorkoutPulse(status: [.concluido, .atual, .pendente])
        WorkoutPulse(status: [.concluido, .concluido, .concluido, .atual, .pendente, .pendente, .pendente, .pendente])
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
