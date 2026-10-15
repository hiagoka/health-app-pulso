import Foundation
import Observation

/// Pedido de ajuste semanal do plano: junta o resumo das sessões da semana
/// com o feedback livre do usuário e pede o ajuste ao repositório (premium).
@MainActor
@Observable
final class PlanAdjustmentViewModel {
    enum Estado: Equatable {
        case ocioso
        case ajustando
        case aplicado(Plano)
        /// O servidor não conseguiu ajustar e devolveu o plano como estava.
        case semMudanca
        case erro(String)
    }

    /// Mesmo limite do schema do `adjust-plan` (`FEEDBACK_MAX_LENGTH`).
    static let limiteFeedback = 500
    /// Quantas sessões recentes buscar: bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    var feedback = ""
    private(set) var estado: Estado = .ocioso

    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository

    init(planRepository: any PlanRepository, workoutRepository: any WorkoutSessionRepository) {
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
    }

    var estaAjustando: Bool { estado == .ajustando }

    var caracteresRestantes: Int { max(0, Self.limiteFeedback - feedback.count) }

    func ajustar(plano: Plano) async {
        guard !estaAjustando else { return }
        let texto = String(feedback.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limiteFeedback))
        estado = .ajustando
        do {
            let sessoes = try await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)
            let resumo = ResumoSemana(plano: plano, sessoes: sessoes)
            guard resumo.temDados || !texto.isEmpty else {
                estado = .erro(AjusteErro.semDados.errorDescription ?? Self.mensagemGenerica)
                return
            }
            let resultado = try await planRepository.adjust(
                plano, resumo: resumo, feedback: texto.isEmpty ? nil : texto
            )
            estado = resultado.aplicado ? .aplicado(resultado.plano) : .semMudanca
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    private static let mensagemGenerica = String(localized: "Algo deu errado ao ajustar seu plano. Tente de novo.")
}
