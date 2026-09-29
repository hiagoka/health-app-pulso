import SwiftUI

/// `NavigationStack` da semana do plano: a lista de dias, a execução do
/// treino, e o resumo ao concluir.
struct PlanFlowView: View {
    let plano: Plano
    let workoutRepository: any WorkoutSessionRepository

    @State private var path: [WorkoutRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            PlanWeekView(plano: plano) { treino in
                path.append(.session(treino))
            }
            .navigationDestination(for: WorkoutRoute.self) { route in
                switch route {
                case .session(let treino):
                    WorkoutSessionView(treino: treino, repository: workoutRepository) { treino, sessao in
                        path.append(.summary(treino, sessao))
                    }
                case .summary(let treino, let sessao):
                    WorkoutSummaryView(treino: treino, sessao: sessao) {
                        path.removeAll()
                    }
                }
            }
        }
    }
}

enum WorkoutRoute: Hashable {
    case session(Treino)
    case summary(Treino, SessaoTreino)
}

#Preview {
    PlanFlowView(plano: .exemplo, workoutRepository: MockWorkoutSessionRepository())
}
