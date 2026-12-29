import Foundation

/// Frases da tela da semana.
enum PlanVoice {
    /// O que falta para fechar a semana.
    static func semana(feitos: Int, total: Int) -> String {
        let faltam = total - feitos
        if faltam <= 0 { return String(localized: "Semana fechada.") }
        if feitos == 0 {
            return faltam == 1
                ? String(localized: "1 treino pela frente.")
                : String(localized: "\(faltam) treinos pela frente.")
        }
        return faltam == 1
            ? String(localized: "Falta 1 para fechar a semana.")
            : String(localized: "Faltam \(faltam) para fechar a semana.")
    }
}
