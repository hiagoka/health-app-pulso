import Foundation
import Observation

/// Situação da semana mostrada em `PlanWeekView`, a partir das sessões locais.
@MainActor
@Observable
final class PlanWeekViewModel {
    /// Bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    private(set) var semana: SemanaTreinos?
    private(set) var agenda: AgendaSemana?

    private let workoutRepository: any WorkoutSessionRepository
    private let montadas: WeekPlanStore
    private var sessoes: [SessaoTreino] = []

    init(workoutRepository: any WorkoutSessionRepository, montadas: WeekPlanStore = WeekPlanStore()) {
        self.workoutRepository = workoutRepository
        self.montadas = montadas
    }

    /// Se a leitura falhar, a tela segue utilizável, só sem o que já foi feito.
    func carregar(plano: Plano) async {
        var sessoes = (try? await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)) ?? []
        for treino in plano.treinos {
            if let ativa = try? await workoutRepository.activeSession(diaIndex: treino.diaIndex) {
                sessoes.append(ativa)
            }
        }
        self.sessoes = sessoes
        atualizar(plano: plano)
    }

    /// Muda o dia dos treinos, só nesta semana.
    func guardar(_ mudanca: AgendaSemana.Mudanca, plano: Plano) {
        montadas.guardar(mudanca.montada)
        atualizar(plano: plano)
    }

    private func atualizar(plano: Plano) {
        let semana = SemanaTreinos(plano: plano, sessoes: sessoes)
        let guardada = montadas.ler()
        let agenda = AgendaSemana(
            plano: plano, semana: semana, sessoes: sessoes, guardada: guardada,
            repetidos: MusculosRepetidos.porDia(plano: plano, sessoes: sessoes)
        )
        // Guarda também a que o app montou, para os dias não mudarem sozinhos.
        if agenda.montada != guardada { montadas.guardar(agenda.montada) }
        self.semana = semana
        self.agenda = agenda
    }
}
