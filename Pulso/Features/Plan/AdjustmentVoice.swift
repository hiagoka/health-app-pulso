import Foundation

/// Frases do cartão de ajuste do plano.
enum AdjustmentVoice {
    static func espera(treinos: Int) -> String {
        switch treinos {
        case 0: String(localized: "Lendo o que você contou")
        case 1: String(localized: "Olhando o seu treino")
        default: String(localized: "Olhando seus \(treinos) treinos")
        }
    }

    static func proposta(ajustes: Int) -> String {
        ajustes == 1 ? String(localized: "1 ajuste no plano") : String(localized: "\(ajustes) ajustes no plano")
    }

    static func aplicado(ajustes: Int) -> String {
        ajustes == 1
            ? String(localized: "1 ajuste já vale no próximo treino")
            : String(localized: "\(ajustes) ajustes já valem no próximo treino")
    }
}
