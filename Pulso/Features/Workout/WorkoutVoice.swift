import Foundation

/// A voz do Pulso durante o treino: uma frase curta que muda com o momento.
/// Sempre a mesma para a mesma série, para não trocar sozinha na tela.
enum WorkoutVoice {
    /// - Parameters:
    ///   - numero: série atual do exercício, a partir de 1.
    ///   - feitas: séries já registradas no treino inteiro.
    static func serie(numero: Int, de series: Int, feitas: Int, total: Int) -> String {
        if feitas == 0 { return String(localized: "Bora começar.") }
        if feitas == total - 1 { return String(localized: "Última. Capricha.") }
        if numero == 1 { return String(localized: "Exercício novo.") }
        if numero == series { return String(localized: "Fecha essa.") }
        if feitas == (total + 1) / 2 { return String(localized: "Passou da metade.") }
        return numero.isMultiple(of: 2)
            ? String(localized: "Pegou o ritmo.")
            : String(localized: "Mais uma.")
    }

    static func descanso(faltam: Int) -> String {
        faltam == 1 ? String(localized: "Respira. Falta uma.") : String(localized: "Respira.")
    }
}
