import Foundation

struct Plano: Codable, Equatable {
    var versao: Int
    var status: PlanoStatus
    var geradoEm: Date
    var objetivo: Objetivo
    var nivel: Nivel
    var diasPorSemana: Int
    var treinos: [Treino]
}
