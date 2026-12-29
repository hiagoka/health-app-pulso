import SwiftUI

/// Destaque do Progresso: os treinos desta semana e, menor, o total até hoje.
struct WeekHighlightCard: View {
    let treinos: Int
    let anterior: Int
    let totalTreinos: Int
    let volumeTotalKg: Double

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("ESTA SEMANA")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                    Text("\(treinos)")
                        .font(Theme.Typography.poster)
                        .contentTransition(.numericText())
                    Text(treinos == 1 ? "treino" : "treinos")
                        .font(Theme.Typography.title3)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityElement(children: .combine)
                Text(ProgressVoice.semana(treinos: treinos, anterior: anterior))
                    .font(Theme.Typography.body)
                    .fixedSize(horizontal: false, vertical: true)
            }

            totais {
                total("\(totalTreinos)", totalTreinos == 1 ? "treino até hoje" : "treinos até hoje")
                if volumeTotalKg > 0 {
                    total(volumeTotalKg.volumeDisplay, "levantados")
                }
            }
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.primary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.primary)
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var totais: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.Spacing.sm))
    }

    private func total(_ valor: String, _ rotulo: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor)
                .font(Theme.Typography.title3)
            Text(rotulo)
                .font(Theme.Typography.subheadline)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        WeekHighlightCard(treinos: 3, anterior: 2, totalTreinos: 12, volumeTotalKg: 21_330)
        WeekHighlightCard(treinos: 1, anterior: 3, totalTreinos: 1, volumeTotalKg: 0)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
