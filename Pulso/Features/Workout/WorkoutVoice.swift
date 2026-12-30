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

    /// A frase do resumo. Quem parou antes do fim também treinou, mas não
    /// ouve que fechou tudo.
    static func conclusao(fracaoFeita: Double, recordes: Int) -> String {
        if recordes == 1 { return String(localized: "Recorde novo!") }
        if recordes > 1 { return String(localized: "\(recordes) recordes novos!") }
        if fracaoFeita >= 1 { return String(localized: "Fechou o treino.") }
        return fracaoFeita >= 0.5
            ? String(localized: "Boa. Passou da metade.")
            : String(localized: "Valeu por aparecer.")
    }

    /// Compara o volume com algo do mundo real, em pesos aproximados. `nil`
    /// quando é pouco para a brincadeira funcionar.
    static func comparacao(volumeKg: Double) -> String? {
        switch volumeKg {
        case ..<150: nil
        case ..<300: String(localized: "Tipo levantar uma moto.")
        case ..<500: String(localized: "Tipo levantar duas motos.")
        case ..<1_000: String(localized: "Tipo levantar um piano de cauda.")
        case ..<1_500: String(localized: "Tipo levantar um carro.")
        case ..<2_000: String(localized: "Tipo levantar um hipopótamo.")
        case ..<3_000: String(localized: "Tipo levantar um rinoceronte.")
        case ..<4_000: String(localized: "Tipo levantar três carros.")
        case ..<5_000: String(localized: "Tipo levantar dois rinocerontes.")
        case ..<10_000: String(localized: "Tipo levantar um elefante.")
        default: String(localized: "Tipo levantar \(Int(volumeKg / 5_000)) elefantes.")
        }
    }

    /// Notificação do fim do descanso, lida fora do app.
    static func fimDoDescanso(exercicio: String, numero: Int) -> String {
        numero == 1
            ? String(localized: "Agora é \(exercicio).")
            : String(localized: "Hora da série \(numero) de \(exercicio).")
    }

    /// Convite para mudar o peso da próxima série.
    static func sugestao(sobe: Bool) -> String {
        sobe ? String(localized: "Sobrou força. Que tal subir o peso?") : String(localized: "Pesou demais. Que tal aliviar?")
    }

    static func descanso(faltam: Int) -> String {
        faltam == 1 ? String(localized: "Respira. Falta uma.") : String(localized: "Respira.")
    }
}
