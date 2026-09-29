import Foundation

enum WorkoutSessionError: LocalizedError {
    case sessionNotFound

    var errorDescription: String? {
        switch self {
        case .sessionNotFound:
            String(localized: "Essa sessão de treino não foi encontrada.")
        }
    }
}
