import Foundation

/// Frases da tela de ajuste do plano.
enum AdjustmentVoice {
    static func proposta(ajustes: Int) -> String {
        ajustes == 1 ? String(localized: "1 ajuste para você") : String(localized: "\(ajustes) ajustes para você")
    }

    /// De onde veio a proposta.
    static func origem(treinos: Int, comentario: Bool) -> String {
        switch (treinos, comentario) {
        case (0, _): String(localized: "Pelo que você contou.")
        case (1, false): String(localized: "Pelo treino que você fez.")
        case (1, true): String(localized: "Pelo treino que você fez e pelo que contou.")
        case (_, false): String(localized: "Pelos \(treinos) treinos que você fez.")
        case (_, true): String(localized: "Pelos \(treinos) treinos que você fez e pelo que contou.")
        }
    }
}
