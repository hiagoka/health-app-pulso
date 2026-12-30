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
    private let escolhas: WorkoutChoiceStore
    private var sessoes: [SessaoTreino] = []

    init(workoutRepository: any WorkoutSessionRepository, escolhas: WorkoutChoiceStore = WorkoutChoiceStore()) {
        self.workoutRepository = workoutRepository
        self.escolhas = escolhas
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

    /// Faz de `treino` o próximo, até ele ser feito ou a semana acabar.
    func escolher(_ treino: Treino, plano: Plano) {
        escolhas.guardar(EscolhaTreino(diaIndex: treino.diaIndex, em: .now))
        atualizar(plano: plano)
    }

    private func atualizar(plano: Plano) {
        semana = SemanaTreinos(plano: plano, sessoes: sessoes, escolha: escolhas.ler())
        repetidos = MusculosRepetidos.porDia(plano: plano, sessoes: sessoes)
    }
}
