import Foundation
import Functions

/// Erro de sincronização, com mensagem amigável. Nunca chega na UI do
/// treino (a sincronização é sempre em segundo plano), mas fica exposto pro
/// diagnóstico e pros testes.
enum WorkoutSyncError: LocalizedError, Equatable {
    case semConexao
    case servidor(status: Int?)
    case desconhecido

    var errorDescription: String? {
        switch self {
        case .semConexao:
            String(localized: "Sem conexão com a internet.")
        case .servidor:
            String(localized: "O servidor não conseguiu salvar a sessão agora.")
        case .desconhecido:
            String(localized: "Falha desconhecida ao sincronizar.")
        }
    }
}

extension WorkoutSyncError {
    init(functionsError: FunctionsError) {
        switch functionsError {
        case .relayError:
            self = .servidor(status: nil)
        case .httpError(let code, _):
            self = .servidor(status: code)
        }
    }

    init(urlError: URLError) {
        self = .semConexao
    }
}
