import SwiftUI

/// Resumo da sessão concluída: os números do treino em destaque e a lista de
/// exercícios feitos.
struct WorkoutSummaryView: View {
    let treino: Treino
    let sessao: SessaoTreino
    let onFechar: () -> Void

    private var exercicios: [Exercicio] { treino.exercicios.sorted { $0.ordem < $1.ordem } }
    private var feitos: [Exercicio] { exercicios.filter { !sessao.registros(para: $0.id).isEmpty } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header
                WorkoutSummaryCard(treino: treino, sessao: sessao)

                if !feitos.isEmpty {
                    WorkoutSection(titulo: "EXERCÍCIOS", itens: feitos) { exercicio in
                        let registros = sessao.registros(para: exercicio.id)
                        WorkoutRow(
                            marca: .feito,
                            titulo: exercicio.nome,
                            detalhe: detalhe(registros),
                            valor: registros.faixaCargaDisplay
                        )
                    }
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: "Salvar treino", action: onFechar)
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
                .background(Theme.Colors.background)
        }
        .background(Theme.Colors.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("TREINO CONCLUÍDO")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .foregroundStyle(Theme.Colors.success)
                Text("\(treino.foco), feito.")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            WorkoutPulse(status: exercicios.map { exercicio in
                sessao.registros(para: exercicio.id).count >= exercicio.series ? .concluido : .pendente
            })
        }
    }

    private func detalhe(_ registros: [RegistroSerie]) -> String {
        guard let rpe = registros.rpeMedioDisplay else { return registros.seriesDisplay }
        return "\(registros.seriesDisplay) · RPE \(rpe)"
    }
}

#Preview("Com carga") {
    WorkoutSummaryView(treino: .exemplo, sessao: .exemploConcluida, onFechar: {})
}

#Preview("Peso do corpo, incompleto") {
    WorkoutSummaryView(treino: .exemploPesoDoCorpo, sessao: .exemploConcluidaPesoDoCorpo, onFechar: {})
}
