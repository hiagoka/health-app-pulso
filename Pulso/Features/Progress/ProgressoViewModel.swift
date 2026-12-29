import Foundation
import Observation

/// Carrega o histórico de sessões e o plano atual e entrega o
/// `ResumoProgresso` pronto para a tela.
@MainActor
@Observable
final class ProgressoViewModel {
    enum Estado: Equatable {
        case carregando
        /// Nenhum treino concluído ainda (ou nenhum plano).
        case vazio
        case pronto(ResumoProgresso)
        case erro(String)
    }

    /// Bem acima do que um usuário acumula em meses de treino.
    private static let sessoesConsideradas = 500

    private(set) var estado: Estado = .carregando
    /// Exercício mostrado no gráfico de evolução.
    var exercicioSelecionado: String?

    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository

    init(planRepository: any PlanRepository, workoutRepository: any WorkoutSessionRepository) {
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
    }

    /// Chamado toda vez que a aba aparece: o plano pode ter sido ajustado e
    /// há treinos novos. Só mostra o loading na primeira carga, para não
    /// piscar a tela em recargas.
    func carregar() async {
        if case .pronto = estado {} else { estado = .carregando }
        do {
            guard let plano = try await planRepository.load() else {
                estado = .vazio
                return
            }
            let sessoes = try await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)
            let resumo = ResumoProgresso(plano: plano, sessoes: sessoes)
            guard resumo.temDados else {
                estado = .vazio
                return
            }
            if let atual = exercicioSelecionado, resumo.evolucao[atual] != nil {} else {
                exercicioSelecionado = resumo.exercicios.first ?? resumo.exerciciosAntigos.first
            }
            estado = .pronto(resumo)
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    private static let mensagemGenerica = String(localized: "Não conseguimos carregar seu progresso. Tente de novo.")
}
