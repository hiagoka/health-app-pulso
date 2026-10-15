import Foundation

/// Uma linha do histórico recente (visível também para quem é free).
struct SessaoRecente: Equatable, Identifiable {
    var id: String
    var foco: String
    var concluidaEm: Date
    var duracao: TimeInterval
    var volumeKg: Double
    var series: Int
}
