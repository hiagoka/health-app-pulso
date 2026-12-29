import SwiftUI

/// Destaque da semana quando não falta nenhum treino.
struct WeekCompleteCard: View {
    let treinos: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("SEMANA COMPLETA")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                Text("\(treinos)")
                    .font(Theme.Typography.poster)
                Text(treinos == 1 ? "treino feito" : "treinos feitos")
                    .font(Theme.Typography.title3)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            Text("Agora descansa. Semana que vem tem mais.")
                .font(Theme.Typography.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.successFill)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.successFill)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        WeekCompleteCard(treinos: 4)
        WeekCompleteCard(treinos: 1)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
