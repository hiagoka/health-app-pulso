import Foundation

extension Treino {
    /// Ex.: "5 exercícios · 16 séries · ~30 min".
    var resumoDisplay: String {
        let quantidade = exercicios.count == 1
            ? String(localized: "1 exercício")
            : String(localized: "\(exercicios.count) exercícios")
        let series = totalSeries == 1
            ? String(localized: "1 série")
            : String(localized: "\(totalSeries) séries")
        return "\(quantidade) · \(series) · ~\(minutosEstimados) min"
    }
}

extension Exercicio {
    /// Ex.: "4 × 8-10".
    var alvoDisplay: String { "\(series) × \(repsAlvo)" }

    /// Carga zero é a convenção do backend para peso corporal.
    var cargaDisplay: String {
        cargaAlvoKg > 0 ? "\(cargaAlvoKg.formatted()) kg" : String(localized: "Peso do corpo")
    }
}
