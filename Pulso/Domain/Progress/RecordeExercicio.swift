import Foundation

/// Melhor série de um exercício: a maior carga já registrada, e em caso de
/// empate a que teve mais repetições.
struct RecordeExercicio: Equatable, Identifiable {
    var exercicio: String
    var cargaKg: Double
    var repeticoes: Int
    var data: Date

    var id: String { exercicio }
}
