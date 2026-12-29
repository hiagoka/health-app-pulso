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

    static func pausar(exercicios: Int) -> String {
        exercicios == 1 ? String(localized: "Pausar 1 exercício") : String(localized: "Pausar \(exercicios) exercícios")
    }

    static func emPausa(exercicios: Int) -> String {
        exercicios == 1 ? String(localized: "1 exercício em pausa") : String(localized: "\(exercicios) exercícios em pausa")
    }

    /// Há quanto tempo um exercício está em pausa.
    static func parado(dias: Int) -> String {
        switch dias {
        case ..<1: String(localized: "parado desde hoje")
        case 1: String(localized: "parado há 1 dia")
        case ..<14: String(localized: "parado há \(dias) dias")
        case ..<60: String(localized: "parado há \(dias / 7) semanas")
        default: String(localized: "parado há \(dias / 30) meses")
        }
    }

    /// O que dizer a quem contou de uma dor, tenha dado para pausar algo ou não.
    static func dor(pausou: Bool) -> String {
        pausou
            ? String(localized: "Eles forçam a região da dor. Se ela continuar ou piorar, procure um médico ou fisioterapeuta.")
            : String(localized: "Não deu para saber o que pausar. Comente onde dói e, até lá, não faça o que doer. Se a dor continuar, procure um médico ou fisioterapeuta.")
    }

    static func aplicado(ajustes: Int) -> String {
        ajustes == 1
            ? String(localized: "1 ajuste já vale no próximo treino")
            : String(localized: "\(ajustes) ajustes já valem no próximo treino")
    }
}
