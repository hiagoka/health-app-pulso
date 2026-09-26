import SwiftUI

/// Indicador de progresso por etapas. `current` começa em 0.
struct StepProgress: View {
    let total: Int
    let current: Int

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index <= current ? Theme.Colors.primary : Theme.Colors.border)
                    .frame(height: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Etapa \(current + 1) de \(total)")
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        StepProgress(total: 4, current: 0)
        StepProgress(total: 4, current: 2)
        StepProgress(total: 4, current: 3)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
