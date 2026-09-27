import Foundation
import Functions

/// Erros da geração/obtenção do plano, com mensagem amigável em português
/// para a tela de erro com "Tentar de novo".
enum PlanoErro: LocalizedError, Equatable {
    case semConexao
    case tempoEsgotado
    case respostaInvalida
    case servidor(status: Int?)
    case desconhecido

    var errorDescription: String? {
        switch self {
        case .semConexao:
            String(localized: "Sem conexão com a internet. Verifique sua rede e tente de novo.")
        case .tempoEsgotado:
            String(localized: "A geração do plano demorou demais. Tente de novo.")
        case .respostaInvalida:
            String(localized: "O plano recebido veio num formato inesperado. Tente de novo.")
        case .servidor:
            String(localized: "Não conseguimos gerar seu plano agora. Tente de novo em instantes.")
        case .desconhecido:
            String(localized: "Algo deu errado ao gerar seu plano. Tente de novo.")
        }
    }
}

extension PlanoErro {
    /// `FunctionsError` (supabase-swift 2.55) só cobre o relay da Supabase e
    /// status HTTP fora da faixa 2xx — nunca falha de rede ou de decode.
    init(functionsError: FunctionsError) {
        switch functionsError {
        case .relayError:
            self = .servidor(status: nil)
        case .httpError(let code, _):
            self = .servidor(status: code)
        }
    }

    /// Falha de transporte (sem internet, timeout) chega como `URLError` cru,
    /// direto do `URLSession` por baixo do `FunctionsClient`.
    init(urlError: URLError) {
        self = urlError.code == .timedOut ? .tempoEsgotado : .semConexao
    }
}
