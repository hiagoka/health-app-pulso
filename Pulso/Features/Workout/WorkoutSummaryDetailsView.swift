import SwiftUI

/// O treino em detalhe, para quem quer conferir: comparação com a última vez,
/// esforço e exercícios feitos.
struct WorkoutSummaryDetailsView: View {
    let viewModel: WorkoutSummaryViewModel
    let resultado: ResultadoTreino

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                if let aMais = resultado.volumeAMaisKg {
                    Label("\(aMais.formatted()) kg a mais que da última vez", systemImage: "arrow.up")
                        .font(Theme.Typography.label)
                        .foregroundStyle(Theme.Colors.success)
                }
                if let medio = resultado.esforcoMedio {
                    WorkoutEffortCard(medio: medio)
                }
                WorkoutSection(titulo: "O QUE VOCÊ FEZ", itens: viewModel.feitos) { exercicio in
                    let registros = viewModel.sessao.registros(para: exercicio.id)
                    WorkoutRow(
                        marca: resultado.recordes.contains(exercicio.id) ? .recorde : .feito,
                        titulo: exercicio.nome,
                        detalhe: registros.count < exercicio.series
                            ? String(localized: "\(registros.count) de \(exercicio.series) séries")
                            : registros.seriesDisplay,
                        valor: registros.faixaCargaDisplay
                    )
                }
            }
            .padding(Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.sm)
        }
        .background(Theme.Colors.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    WorkoutSummaryDetailsView(
        viewModel: WorkoutSummaryViewModel(
            treino: .exemplo, sessao: .exemploConcluida, repository: MockWorkoutSessionRepository()
        ),
        resultado: ResultadoTreino(treino: .exemplo, sessao: .exemploConcluida, historico: [.exemploAnterior])
    )
}
