import SwiftUI

/// O esforço do treino inteiro, com o mesmo rosto usado em cada série.
struct WorkoutEffortCard: View {
    let medio: Double

    private var nivel: EffortLevel { EffortLevel(rpe: Int(medio.rounded())) }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            EffortFace(intensidade: nivel.intensidade)
            VStack(alignment: .leading, spacing: 2) {
                Text("Esforço do treino")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text(nivel.nome)
                    .font(Theme.Typography.label)
                    .foregroundStyle(Theme.Colors.text)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        WorkoutEffortCard(medio: 3)
        WorkoutEffortCard(medio: 8.3)
        WorkoutEffortCard(medio: 10)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
