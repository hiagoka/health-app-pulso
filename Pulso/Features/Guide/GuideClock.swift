import Foundation

/// O tempo de uma dica na tela, que para enquanto o dedo segura.
struct GuideClock: Equatable {
    private var acumulado: TimeInterval = 0
    private var desde: Date?

    init(agora: Date) { desde = agora }

    var pausado: Bool { desde == nil }

    func decorrido(em agora: Date) -> TimeInterval {
        acumulado + (desde.map { max(0, agora.timeIntervalSince($0)) } ?? 0)
    }

    mutating func pausar(em agora: Date) {
        acumulado = decorrido(em: agora)
        desde = nil
    }

    mutating func continuar(em agora: Date) {
        if desde == nil { desde = agora }
    }
}
