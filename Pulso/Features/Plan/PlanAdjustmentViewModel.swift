import Foundation
import Observation

/// Ajuste semanal do plano (premium): pede uma proposta à IA a partir dos
/// treinos feitos e só grava quando o usuário aceita. Um comentário é
/// opcional e gera outra proposta.
@MainActor
@Observable
final class PlanAdjustmentViewModel {
    enum Estado: Equatable {
        case ajustando
        /// O que mudaria. Ainda não está gravado.
        case proposta(Plano, [MudancaExercicio])
        /// A IA olhou e manteve tudo.
        case semMudancas
        /// Sem treino nem comentário não há o que analisar.
        case semTreinos
        case aplicado(Plano)
        case erro(String)
    }

    /// Mesmo limite do schema do `adjust-plan` (`FEEDBACK_MAX_LENGTH`).
    static let limiteFeedback = 500
    /// Quantas sessões recentes buscar: bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    var feedback = ""
    private(set) var estado: Estado = .ajustando
    private(set) var origem = ""

    private var pedindo = false
    private let plano: Plano
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository

    init(plano: Plano, planRepository: any PlanRepository, workoutRepository: any WorkoutSessionRepository) {
        self.plano = plano
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
    }

    /// Sempre a partir do plano atual, e não da proposta anterior: senão, um
    /// comentário somaria o mesmo ajuste duas vezes.
    func ajustar() async {
        guard !pedindo else { return }
        pedindo = true
        defer { pedindo = false }
        let texto = String(feedback.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limiteFeedback))
        estado = .ajustando
        do {
            let sessoes = try await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)
            let resumo = ResumoSemana(plano: plano, sessoes: sessoes)
            guard resumo.temDados || !texto.isEmpty else {
                estado = .semTreinos
                return
            }
            let resultado = try await planRepository.adjust(
                plano, resumo: resumo, feedback: texto.isEmpty ? nil : texto
            )
            guard resultado.ajustado else {
                estado = .erro(Self.mensagemSemAjuste)
                return
            }
            origem = AdjustmentVoice.origem(treinos: resumo.treinosConcluidos, comentario: !texto.isEmpty)
            let mudancas = resultado.plano.mudancas(desde: plano)
            estado = mudancas.isEmpty ? .semMudancas : .proposta(resultado.plano, mudancas)
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    /// Grava a proposta que está na tela.
    func aceitar() async {
        guard case .proposta(let novo, _) = estado else { return }
        do {
            try await planRepository.aplicarAjuste(novo)
            estado = .aplicado(novo)
        } catch {
            estado = .erro(String(localized: "Não conseguimos salvar o plano novo. Tente de novo."))
        }
    }

    private static let mensagemSemAjuste = String(localized: "Não conseguimos ajustar agora. Seu plano continua o mesmo.")
    private static let mensagemGenerica = String(localized: "Algo deu errado ao ajustar seu plano. Tente de novo.")
}
