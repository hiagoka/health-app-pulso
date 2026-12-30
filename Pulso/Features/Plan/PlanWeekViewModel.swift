import Foundation
import Observation

/// Situação da semana mostrada em `PlanWeekView`, a partir das sessões locais.
@MainActor
@Observable
final class PlanWeekViewModel {
    /// Bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    private(set) var semana: SemanaTreinos?
    /// Por dia do plano, o que ele repete de hoje ou de ontem.
    private(set) var repetidos: [Int: MusculosRepetidos] = [:]

    private let workoutRepository: any WorkoutSessionRepository
    private let ordens: WeekOrderStore
    private var sessoes: [SessaoTreino] = []

    init(workoutRepository: any WorkoutSessionRepository, ordens: WeekOrderStore = WeekOrderStore()) {
        self.workoutRepository = workoutRepository
        self.ordens = ordens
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

    /// Guarda a ordem dos treinos que faltam, até a semana acabar.
    func ordenar(_ treinos: [Treino], plano: Plano) {
        ordens.guardar(OrdemSemana(dias: treinos.map(\.diaIndex), em: .now))
        atualizar(plano: plano)
    }

    private func atualizar(plano: Plano) {
        semana = SemanaTreinos(plano: plano, sessoes: sessoes, ordem: ordens.ler())
        repetidos = MusculosRepetidos.porDia(plano: plano, sessoes: sessoes)
    }
}
