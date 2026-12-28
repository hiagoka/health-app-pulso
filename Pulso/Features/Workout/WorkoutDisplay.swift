import Foundation

extension Exercicio {
    /// Ex.: "10 reps" ou, em exercícios isométricos, "30 s".
    func feitoDisplay(_ registro: RegistroSerie) -> String {
        if alvoEmSegundos { return "\(registro.repeticoes) s" }
        return registro.repeticoes == 1
            ? String(localized: "1 rep")
            : String(localized: "\(registro.repeticoes) reps")
    }
}

extension RegistroSerie {
    /// Carga zero é a convenção do backend para peso corporal.
    var cargaDisplay: String {
        cargaKg > 0 ? "\(cargaKg.formatted()) kg" : String(localized: "Peso do corpo")
    }
}

extension Collection where Element == RegistroSerie {
    /// Ex.: "3 séries".
    var seriesDisplay: String {
        count == 1 ? String(localized: "1 série") : String(localized: "\(count) séries")
    }

    /// Ex.: "40 kg", "40 a 42,5 kg" ou "Peso do corpo".
    var faixaCargaDisplay: String {
        guard let menor = map(\.cargaKg).min(), let maior = map(\.cargaKg).max(), maior > 0 else {
            return String(localized: "Peso do corpo")
        }
        if menor == maior { return "\(maior.formatted()) kg" }
        return String(localized: "\(menor.formatted()) a \(maior.formatted()) kg")
    }

    /// Média do RPE com uma casa, ou `nil` se nenhuma série tem RPE.
    var rpeMedioDisplay: String? {
        let valores = compactMap(\.rpe)
        guard !valores.isEmpty else { return nil }
        let media = Double(valores.reduce(0, +)) / Double(valores.count)
        return media.formatted(.number.precision(.fractionLength(0...1)))
    }
}

extension TimeInterval {
    /// Ex.: "01:30".
    var cronometroDisplay: String {
        let total = Swift.max(0, Int(self))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
