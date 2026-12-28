import Observation

/// Situação da semana mostrada em `PlanWeekView`, a partir das sessões locais.
@MainActor
@Observable
final class PlanWeekViewModel {
    /// Bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    private(set) var semana: SemanaTreinos?

    private let workoutRepository: any WorkoutSessionRepository

    init(workoutRepository: any WorkoutSessionRepository) {
        self.workoutRepository = workoutRepository
    }

    /// Se a leitura falhar, a tela segue utilizável, só sem o que já foi feito.
    func carregar(plano: Plano) async {
        var sessoes = (try? await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)) ?? []
        for treino in plano.treinos {
            if let ativa = try? await workoutRepository.activeSession(diaIndex: treino.diaIndex) {
                sessoes.append(ativa)
            }
        }
        semana = SemanaTreinos(plano: plano, sessoes: sessoes)
    }
}
