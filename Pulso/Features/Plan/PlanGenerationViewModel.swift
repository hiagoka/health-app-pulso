import Foundation
import Observation

@MainActor
@Observable
final class PlanGenerationViewModel {
    enum Estado: Equatable {
        case carregando
        case sucesso(Plano)
        /// A IA falhou e veio um plano genérico, ainda não salvo: o usuário
        /// escolhe entre tentar de novo e começar com ele.
        case reserva(Plano)
        case erro(String)
    }

    private(set) var estado: Estado = .carregando
    /// O plano reserva não pôde ser salvo; ele continua oferecido.
    private(set) var falhaAoSalvarReserva = false

    private let onboarding: OnboardingData
    private let repository: any PlanRepository

    init(onboarding: OnboardingData, repository: any PlanRepository) {
        self.onboarding = onboarding
        self.repository = repository
    }

    func gerar() async {
        falhaAoSalvarReserva = false
        estado = .carregando
        do {
            let resultado = try await repository.generate(from: onboarding)
            estado = resultado.reserva ? .reserva(resultado.plano) : .sucesso(resultado.plano)
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    /// Começa com o plano genérico que está sendo oferecido.
    func usarReserva() async {
        guard case .reserva(let plano) = estado else { return }
        falhaAoSalvarReserva = false
        do {
            try await repository.usarReserva(plano)
            estado = .sucesso(plano)
        } catch {
            falhaAoSalvarReserva = true
        }
    }

    private static let mensagemGenerica = String(localized: "Algo deu errado ao gerar seu plano. Tente de novo.")
}
