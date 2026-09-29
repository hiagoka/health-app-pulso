import Foundation

/// Um exercício dentro de um `Treino`. `series` é a contagem de séries
/// prescritas (equivalente a `sets` no backend); `seriesPlanejadas` expande
/// essa contagem em `Serie` individuais para a tela de execução do treino.
struct Exercicio: Codable, Equatable, Hashable, Identifiable {
    var id: String
    var ordem: Int
    var nome: String
    var series: Int
    var repsAlvo: String
    var cargaAlvoKg: Double
    var descansoSegundos: Int?
    var observacoes: String?
}

extension Exercicio {
    var seriesPlanejadas: [Serie] {
        guard series > 0 else { return [] }
        return (1...series).map { numero in
            Serie(numero: numero, repsAlvo: repsAlvo, cargaAlvoKg: cargaAlvoKg)
        }
    }
}
