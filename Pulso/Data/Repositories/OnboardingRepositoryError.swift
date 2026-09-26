import Foundation

enum OnboardingRepositoryError: LocalizedError {
    case corruptedRecord

    var errorDescription: String? {
        switch self {
        case .corruptedRecord:
            String(localized: "As respostas salvas do onboarding estão inválidas")
        }
    }
}
