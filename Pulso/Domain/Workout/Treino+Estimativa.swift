extension Treino {
    private static let segundosPorSerie = 40
    private static let descansoPadrao = 60

    var totalSeries: Int { exercicios.reduce(0) { $0 + $1.series } }

    /// Duração aproximada, arredondada para múltiplos de 5 minutos: tempo de
    /// execução de cada série mais o descanso prescrito.
    var minutosEstimados: Int {
        let segundos = exercicios.reduce(0) { total, exercicio in
            total + exercicio.series * (Self.segundosPorSerie + (exercicio.descansoSegundos ?? Self.descansoPadrao))
        }
        return max(5, Int((Double(segundos) / 300).rounded()) * 5)
    }
}
