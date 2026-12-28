import SwiftUI

/// Progresso do treino: um trecho por exercício, que enche a cada série e
/// fica verde quando o exercício termina.
struct WorkoutProgressBar: View {
    /// Fração feita de cada exercício, de 0 a 1.
    let fracoes: [Double]

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(Array(fracoes.enumerated()), id: \.offset) { _, fracao in
                GeometryReader { geometry in
                    Capsule()
                        .fill(fracao >= 1 ? Theme.Colors.successFill : Theme.Colors.primary)
                        .frame(width: geometry.size.width * min(1, max(0, fracao)))
                }
                .background(Theme.Colors.surfaceElevated)
                .clipShape(Capsule())
            }
        }
        .frame(height: 6)
        .animation(.smooth, value: fracoes)
    }
}

#Preview {
    WorkoutProgressBar(fracoes: [1, 0.5, 0, 0])
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
