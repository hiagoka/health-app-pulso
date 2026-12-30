import SwiftUI

/// Destaque da semana: o próximo treino (ou o que está em andamento), com os
/// números do dia e o botão de começar.
struct NextWorkoutCard: View {
    let treino: Treino
    /// Ex.: "HOJE" ou "SEXTA". `nil` quando ele não tem dia.
    let quando: String?
    let emAndamento: Bool
    let onComecar: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text(rotulo)
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                Text(treino.foco)
                    .font(Theme.Typography.title)
                    .fixedSize(horizontal: false, vertical: true)
            }

            numeros {
                numero("\(treino.exercicios.count)", treino.exercicios.count == 1 ? "exercício" : "exercícios")
                numero("\(treino.totalSeries)", treino.totalSeries == 1 ? "série" : "séries")
                numero("~\(treino.minutosEstimados)", "minutos")
            }

            PrimaryButton(
                title: emAndamento ? "Continuar treino" : "Começar treino",
                variant: .onPrimary,
                systemImage: "play.fill",
                action: onComecar
            )
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.primary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.primary)
    }

    private var rotulo: String {
        if emAndamento { return String(localized: "EM ANDAMENTO") }
        return [String(localized: "PRÓXIMO TREINO"), quando].compactMap(\.self).joined(separator: " · ")
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var numeros: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.Spacing.sm))
    }

    private func numero(_ valor: String, _ rotulo: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor)
                .font(Theme.Typography.title2)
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
    ScrollView {
        VStack(spacing: Theme.Spacing.lg) {
            NextWorkoutCard(treino: .exemplo, quando: "HOJE", emAndamento: false, onComecar: {})
            NextWorkoutCard(treino: .exemplo, quando: nil, emAndamento: true, onComecar: {})
        }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
