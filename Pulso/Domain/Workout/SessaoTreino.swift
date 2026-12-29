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
    /// Foco do dia e nomes dos exercícios (por id), gravados quando o plano em
    /// que o treino foi feito é trocado (ver `guardandoNomes(de:)`). `nil`
    /// enquanto o plano atual ainda sabe responder.
    var foco: String?
    var nomes: [String: String]?

    var concluida: Bool { concluidaEm != nil }

    /// Depois deste tempo sem concluir, o treino foi abandonado: não é
    /// retomado nem aparece como o próximo.
    static let validadeEmAndamento: TimeInterval = 12 * 60 * 60

    func emAndamento(em agora: Date = .now) -> Bool {
        !concluida && agora.timeIntervalSince(iniciadaEm) < Self.validadeEmAndamento
    }

    /// Quando o treino foi feito, ou `nil` se não foi: concluir sem registrar
    /// nenhuma série não conta.
    var feitoEm: Date? { registros.isEmpty ? nil : concluidaEm }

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

    /// Copia do plano o que só ele sabe deste treino, para o histórico
    /// continuar legível depois que o plano mudar. O que já foi gravado fica.
    func guardandoNomes(de plano: Plano) -> SessaoTreino {
        guard !registros.isEmpty else { return self }
        var copia = self
        copia.foco = foco ?? plano.treinos.first { $0.diaIndex == diaIndex }?.foco
        let feitos = Set(registros.map(\.exercicioId))
        for exercicio in plano.treinos.flatMap(\.exercicios)
        where feitos.contains(exercicio.id) && copia.nomes?[exercicio.id] == nil {
            copia.nomes = (copia.nomes ?? [:]).merging([exercicio.id: exercicio.nome]) { antigo, _ in antigo }
        }
        return copia
    }
}
