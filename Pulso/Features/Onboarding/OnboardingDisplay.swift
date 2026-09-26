import Foundation

extension Objetivo {
    var displayName: String {
        switch self {
        case .perdaPeso: String(localized: "Perda de peso")
        case .ganhoMassa: String(localized: "Ganho de massa")
        case .condicionamento: String(localized: "Condicionamento")
        case .forca: String(localized: "Força")
        case .saudeGeral: String(localized: "Saúde geral")
        }
    }
}

extension Nivel {
    var displayName: String {
        switch self {
        case .iniciante: String(localized: "Iniciante")
        case .intermediario: String(localized: "Intermediário")
        case .avancado: String(localized: "Avançado")
        }
    }
}

extension Equipamento {
    var displayName: String {
        switch self {
        case .nenhum: String(localized: "Nenhum (peso do corpo)")
        case .halteres: String(localized: "Halteres")
        case .barraAnilhas: String(localized: "Barra e anilhas")
        case .maquinasAcademia: String(localized: "Máquinas de academia")
        case .elasticos: String(localized: "Elásticos")
        case .kettlebell: String(localized: "Kettlebell")
        }
    }
}

extension OnboardingDraft {
    /// Texto da resposta de dias, com singular e plural.
    static func diasDisplayName(_ dias: Int) -> String {
        dias == 1 ? String(localized: "1 dia") : String(localized: "\(dias) dias")
    }
}
