import Foundation
import Observation

/// Troca de um exercício (premium): lê o equipamento do onboarding, manda o
/// motivo opcional, mostra as opções da IA e grava a que o usuário escolher.
@MainActor
@Observable
final class ExerciseSwapViewModel {
    enum Estado: Equatable {
        case ocioso
        case buscando
        case trocando
        case trocado(TrocaExercicioResultado)
        case erro(String)
    }

    /// Mesmo limite do schema do `substitute-exercise` (`REASON_MAX_LENGTH`).
    static let limiteMotivo = 300

    let exercicio: Exercicio
    var motivo = ""
    private(set) var estado: Estado = .ocioso
    /// Continuam na tela se a busca por outras falhar.
    private(set) var opcoes: [AlternativaTroca] = []

    private var jaVistas: [String] = []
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

    var ocupado: Bool { estado == .buscando || estado == .trocando }

    var caracteresRestantes: Int { max(0, Self.limiteMotivo - motivo.count) }

    /// Busca as opções. De novo, traz outras, sem repetir as que já apareceram.
    func buscar() async {
        guard !ocupado else { return }
        let texto = String(motivo.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limiteMotivo))
        estado = .buscando
        do {
            guard let onboarding = try await onboardingRepository.load() else { throw TrocaExercicioErro.semEquipamento }
            opcoes = try await planRepository.alternativas(
                exercicioId: exercicio.id,
                equipamento: onboarding.equipamento,
                motivo: texto.isEmpty ? nil : texto,
                jaVistas: jaVistas
            )
            jaVistas += opcoes.map(\.exercicio.nome)
            estado = .ocioso
        } catch {
            estado = .erro(Self.mensagem(error))
        }
    }

    func escolher(_ opcao: AlternativaTroca) async {
        guard !ocupado else { return }
        estado = .trocando
        do {
            estado = .trocado(try await planRepository.substituir(exercicioId: exercicio.id, por: opcao.exercicio))
        } catch {
            estado = .erro(Self.mensagem(error))
        }
    }

    private static func mensagem(_ erro: any Error) -> String {
        (erro as? any LocalizedError)?.errorDescription
            ?? String(localized: "Algo deu errado ao trocar o exercício. Tente de novo.")
    }
}
