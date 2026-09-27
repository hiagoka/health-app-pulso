import Foundation
import Observation

@MainActor
@Observable
final class PlanGenerationViewModel {
    enum Estado: Equatable {
        case carregando
        case sucesso(Plano)
        case erro(String)
    }

    private(set) var estado: Estado = .carregando

    private let onboarding: OnboardingData
    private let repository: any PlanRepository

    init(onboarding: OnboardingData, repository: any PlanRepository) {
        self.onboarding = onboarding
        self.repository = repository
    }

    func gerar() async {
        estado = .carregando
        do {
            let plano = try await repository.generate(from: onboarding)
            estado = .sucesso(plano)
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    private static let mensagemGenerica = String(localized: "Algo deu errado ao gerar seu plano. Tente de novo.")
}
