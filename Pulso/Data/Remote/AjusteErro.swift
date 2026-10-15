import Foundation
import Functions

/// Erros do ajuste do plano, com mensagem amigável em português. Separado de
/// `PlanoErro` porque as mensagens daquele falam de "gerar" o plano.
enum AjusteErro: LocalizedError, Equatable {
    case semDados
    case premiumNecessario
    case semConexao
    case tempoEsgotado
    case respostaInvalida
    case servidor(status: Int?)
    case desconhecido

    var errorDescription: String? {
        switch self {
        case .semDados:
            String(localized: "Conclua ao menos um treino ou escreva um feedback para ajustar seu plano.")
        case .premiumNecessario:
            String(localized: "O ajuste do plano é um recurso do Pulso Premium.")
        case .semConexao:
            String(localized: "Sem conexão com a internet. Verifique sua rede e tente de novo.")
        case .tempoEsgotado:
            String(localized: "O ajuste do plano demorou demais. Tente de novo.")
        case .respostaInvalida:
            String(localized: "O plano ajustado veio num formato inesperado. Tente de novo.")
        case .servidor:
            String(localized: "Não conseguimos ajustar seu plano agora. Tente de novo em instantes.")
        case .desconhecido:
            String(localized: "Algo deu errado ao ajustar seu plano. Tente de novo.")
        }
    }
}

extension AjusteErro {
    /// O `adjust-plan` responde 403 quando o entitlement no servidor não é premium.
    init(functionsError: FunctionsError) {
        switch functionsError {
        case .relayError:
            self = .servidor(status: nil)
        case .httpError(let code, _):
            self = code == 403 ? .premiumNecessario : .servidor(status: code)
        }
    }

    init(urlError: URLError) {
        self = urlError.code == .timedOut ? .tempoEsgotado : .semConexao
    }
}
