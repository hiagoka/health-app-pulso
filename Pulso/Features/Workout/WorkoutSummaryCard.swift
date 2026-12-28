import SwiftUI

/// Destaque do resumo: o volume levantado (ou a duração, num treino só com o
/// peso do corpo) e os outros números da sessão.
struct WorkoutSummaryCard: View {
    let treino: Treino
    let sessao: SessaoTreino

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var temVolume: Bool { sessao.volumeTotalKg > 0 }
    private var minutos: Int { Int(((sessao.duracao ?? 0) / 60).rounded()) }

    var body: some View {
        let numeros = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.md))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.Spacing.sm))

        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            if temVolume {
                numero("\(sessao.volumeTotalKg.formatted()) kg", "levantados no total", fonte: Theme.Typography.largeTitle)
            } else {
                numero("\(minutos) min", "de treino", fonte: Theme.Typography.largeTitle)
            }

            numeros {
                if temVolume {
                    numero("\(minutos)", minutos == 1 ? "minuto" : "minutos")
                }
                numero("\(sessao.registros.count)/\(treino.totalSeries)", "séries")
                if let rpe = sessao.registros.rpeMedioDisplay {
                    numero(rpe, "RPE médio")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.successSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func numero(
        _ valor: String,
        _ rotulo: LocalizedStringKey,
        fonte: Font = Theme.Typography.title2
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor)
                .font(fonte)
                .foregroundStyle(Theme.Colors.text)
            Text(rotulo)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        WorkoutSummaryCard(treino: .exemplo, sessao: .exemploConcluida)
        WorkoutSummaryCard(treino: .exemploPesoDoCorpo, sessao: .exemploConcluidaPesoDoCorpo)
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
