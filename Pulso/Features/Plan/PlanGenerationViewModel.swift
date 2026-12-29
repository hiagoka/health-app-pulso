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
        /// A geração grátis já tinha sido usada e veio o plano daquela vez, que
        /// não segue as respostas de agora. Já está salvo.
        case anterior(Plano)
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

    /// O plano reserva não considera a dor, e o anterior pode não considerar.
    var temDor: Bool { onboarding.dor != nil }

    func gerar() async {
        falhaAoSalvarReserva = false
        estado = .carregando
        do {
            let resultado = try await repository.generate(from: onboarding)
            if resultado.reserva {
                estado = .reserva(resultado.plano)
            } else if resultado.anterior, temDor || !resultado.plano.segue(onboarding) {
                estado = .anterior(resultado.plano)
            } else {
                estado = .sucesso(resultado.plano)
            }
        } catch let erro as LocalizedError {
            estado = .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            estado = .erro(Self.mensagemGenerica)
        }
    }

    func continuarComAnterior() {
        guard case .anterior(let plano) = estado else { return }
        estado = .sucesso(plano)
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
