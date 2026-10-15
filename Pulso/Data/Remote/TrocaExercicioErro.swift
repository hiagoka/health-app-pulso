import Foundation
import Functions

/// Erros da troca de exercício, com mensagem amigável em português.
enum TrocaExercicioErro: LocalizedError, Equatable {
    case exercicioNaoEncontrado
    case semEquipamento
    case premiumNecessario
    /// A IA não achou uma alternativa válida (a function respondeu 502).
    case semAlternativa
    case semConexao
    case tempoEsgotado
    case respostaInvalida
    case servidor(status: Int?)
    case desconhecido

    var errorDescription: String? {
        switch self {
        case .exercicioNaoEncontrado:
            String(localized: "Não encontramos esse exercício no seu plano.")
        case .semEquipamento:
            String(localized: "Não encontramos o equipamento que você informou no onboarding.")
        case .premiumNecessario:
            String(localized: "Trocar exercícios com IA é um recurso do Pulso Premium.")
        case .semAlternativa:
            String(localized: "Não conseguimos sugerir uma alternativa agora. Tente de novo em instantes.")
        case .semConexao:
            String(localized: "Sem conexão com a internet. Verifique sua rede e tente de novo.")
        case .tempoEsgotado:
            String(localized: "A troca do exercício demorou demais. Tente de novo.")
        case .respostaInvalida:
            String(localized: "A alternativa veio num formato inesperado. Tente de novo.")
        case .servidor:
            String(localized: "Não conseguimos trocar o exercício agora. Tente de novo em instantes.")
        case .desconhecido:
            String(localized: "Algo deu errado ao trocar o exercício. Tente de novo.")
        }
    }
}

extension TrocaExercicioErro {
    init(functionsError: FunctionsError) {
        switch functionsError {
        case .relayError:
            self = .servidor(status: nil)
        case .httpError(let code, _):
            switch code {
            case 403: self = .premiumNecessario
            case 502: self = .semAlternativa
            default: self = .servidor(status: code)
            }
        }
    }

    init(urlError: URLError) {
        self = urlError.code == .timedOut ? .tempoEsgotado : .semConexao
    }
}
