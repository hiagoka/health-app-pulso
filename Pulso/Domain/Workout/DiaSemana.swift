import Foundation

/// Dia da semana, com os mesmos números do `Calendar` (domingo é 1).
enum DiaSemana: Int, CaseIterable, Codable, Sendable {
    case domingo = 1, segunda, terca, quarta, quinta, sexta, sabado
}

/// Em que dia cai cada treino desta semana: os feitos, no dia em que foram
/// feitos, e os que faltam, nos dias que a pessoa escolheu, de hoje em diante.
struct CalendarioSemana: Equatable {
    /// Os sete dias desta semana, na ordem do aparelho.
    let dias: [Date]
    /// Os que a pessoa marcou. Servem só para organizar a rotina: não vão para a
    /// IA, e podem ser mais ou menos que os treinos do plano.
    let diasDeTreino: Set<DiaSemana>
    /// Os dias marcados que ainda podem receber um treino.
    private(set) var livres: [Date]
    private(set) var feitos: [Int: Date]
    let agora: Date
    let calendar: Calendar

    init(
        plano: Plano, semana: SemanaTreinos, sessoes: [SessaoTreino], diasDeTreino: Set<DiaSemana>,
        agora: Date = .now, calendar: Calendar = .current
    ) {
        let hoje = calendar.startOfDay(for: agora)
        let inicio = calendar.dateInterval(of: .weekOfYear, for: agora)?.start ?? hoje
        let dias = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: inicio) }
        self.agora = agora
        self.calendar = calendar
        self.dias = dias
        self.diasDeTreino = diasDeTreino

        feitos = [:]
        for sessao in sessoes {
            guard semana.diasConcluidos.contains(sessao.diaIndex), let fim = sessao.feitoEm,
                  calendar.isDate(fim, equalTo: agora, toGranularity: .weekOfYear), fim >= plano.comecouEm ?? .distantPast else { continue }
            feitos[sessao.diaIndex] = max(feitos[sessao.diaIndex] ?? .distantPast, fim)
        }
        let treinouHoje = feitos.values.contains { calendar.isDate($0, inSameDayAs: agora) }
        livres = dias.filter { dia in
            guard let nome = DiaSemana(rawValue: calendar.component(.weekday, from: dia)), diasDeTreino.contains(nome)
            else { return false }
            return dia > hoje || (dia == hoje && !treinouHoje)
        }
    }

    /// O dia de cada treino. Fica de fora o que não cabe mais na semana.
    /// - Parameter faltam: os que faltam, na ordem em que serão feitos.
    func datas(_ faltam: [Int], emAndamento: Int?) -> [Int: Date] {
        var datas = feitos
        var livres = livres
        if let emAndamento {
            datas[emAndamento] = calendar.startOfDay(for: agora)
            livres.removeAll { calendar.isDate($0, inSameDayAs: agora) }
        }
        for (dia, data) in zip(faltam.filter { $0 != emAndamento }, livres) { datas[dia] = data }
        return datas
    }

    func treinou(em data: Date) -> Bool { feitos.values.contains { calendar.isDate($0, inSameDayAs: data) } }

    /// Quantos dias de hoje até `data`.
    func diasAte(_ data: Date) -> Int { distancia(agora, data) }

    func distancia(_ de: Date, _ ate: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: de), to: calendar.startOfDay(for: ate)).day ?? 0
    }

    func diaSemana(_ data: Date) -> DiaSemana {
        DiaSemana(rawValue: calendar.component(.weekday, from: data)) ?? .domingo
    }
}
