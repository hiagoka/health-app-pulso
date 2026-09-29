import Foundation

/// Uma série efetivamente executada e registrada pelo usuário. Diferente de
/// `Serie` (o alvo planejado, em `Exercicio.seriesPlanejadas`), isto é o que
/// de fato aconteceu: carga, repetições e RPE reais.
struct RegistroSerie: Codable, Equatable, Hashable, Identifiable {
    var id: String
    var exercicioId: String
    /// Qual série do exercício, 1-based, na ordem em que foi feita.
    var numero: Int
    var cargaKg: Double
    var repeticoes: Int
    /// Esforço percebido, escala de Borg CR10 (1 a 10). Opcional até o
    /// usuário preencher.
    var rpe: Int?
    var completedAt: Date
}
