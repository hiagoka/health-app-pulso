import Foundation

/// Uma execução de um `Treino` (dia do plano): quando começou, quando (se)
/// terminou, e cada série registrada. `diaIndex` referencia o `Treino` do
/// plano ativo, não um id próprio — no v1 só existe um plano ativo por vez.
struct SessaoTreino: Codable, Equatable, Hashable, Identifiable {
    var id: String
    var diaIndex: Int
    var iniciadaEm: Date
    var concluidaEm: Date?
    var registros: [RegistroSerie]

    var concluida: Bool { concluidaEm != nil }

    /// Volume total levantado (carga × repetições, somado).
    var volumeTotalKg: Double {
        registros.reduce(0) { $0 + $1.cargaKg * Double($1.repeticoes) }
    }

    /// Média do RPE entre as séries que têm RPE preenchido. `nil` se nenhuma tiver.
    var rpeMedio: Double? {
        let valores = registros.compactMap(\.rpe)
        guard !valores.isEmpty else { return nil }
        return Double(valores.reduce(0, +)) / Double(valores.count)
    }

    /// Duração da sessão, só depois de concluída.
    var duracao: TimeInterval? {
        guard let concluidaEm else { return nil }
        return concluidaEm.timeIntervalSince(iniciadaEm)
    }

    func registros(para exercicioId: String) -> [RegistroSerie] {
        registros.filter { $0.exercicioId == exercicioId }
    }
}
