import Foundation
import Observation

/// Pedido de troca de um exercício (premium): lê o equipamento do onboarding,
/// manda o motivo opcional e pede a alternativa ao repositório.
@MainActor
@Observable
final class ExerciseSwapViewModel {
    enum Estado: Equatable {
        case ocioso
        case trocando
        case trocado(TrocaExercicioResultado)
        case erro(String)
    }

    /// Mesmo limite do schema do `substitute-exercise` (`REASON_MAX_LENGTH`).
    static let limiteMotivo = 300

    let exercicio: Exercicio
    var motivo = ""
    private(set) var estado: Estado = .ocioso

    private let planRepository: any PlanRepository
    private let onboardingRepository: any OnboardingRepository

    init(
        exercicio: Exercicio,
        planRepository: any PlanRepository,
        onboardingRepository: any OnboardingRepository
    ) {
        self.exercicio = exercicio
        self.planRepository = planRepository
        self.onboardingRepository = onboardingRepository
    }

    var estaTrocando: Bool { estado == .trocando }

    var caracteresRestantes: Int { max(0, Self.limiteMotivo - motivo.count) }

    func trocar() async {
        guard !estaTrocando else { return }
        let texto = String(motivo.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limiteMotivo))
        estado = .trocando
        do {
            guard let onboarding = try await onboardingRepository.load() else {
                estado = .erro(TrocaExercicioErro.semEquipamento.errorDescription ?? Self.mensagemGenerica)
                return
            }
            let resultado = try await planRepository.substituir(
                exercicioId: exercicio.id,
                equipamento: onboarding.equipamento,
                motivo: texto.isEmpty ? nil : texto
            )
            estado = .trocado(resultado)
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    private static let mensagemGenerica = String(localized: "Algo deu errado ao trocar o exercício. Tente de novo.")
}
