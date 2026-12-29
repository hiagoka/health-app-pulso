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
    /// Opcional para os planos gravados antes de existir a pausa continuarem
    /// legíveis. Quem lê usa `pausado`.
    var emPausa: Bool?
    /// Quando entrou em pausa. `nil` nas pausas de antes de existir a data.
    var pausadoEm: Date?
}

extension Exercicio {
    var seriesPlanejadas: [Serie] {
        guard series > 0 else { return [] }
        return (1...series).map { numero in
            Serie(numero: numero, repsAlvo: repsAlvo, cargaAlvoKg: cargaAlvoKg)
        }
    }

    /// `true` para exercícios isométricos, com alvo em tempo (ex.: prancha,
    /// `repsAlvo` "30-45s") em vez de repetições. A IA e o plano de fallback
    /// usam essa convenção: um "s" logo depois do número é tempo, não reps
    /// ("20-30s por lado" também vale).
    var alvoEmSegundos: Bool {
        repsAlvo.range(of: #"\d\s*s\b"#, options: .regularExpression) != nil
    }
}
