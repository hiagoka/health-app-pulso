import Foundation

/// Dia da semana, com os mesmos números do `Calendar` (domingo é 1).
enum DiaSemana: Int, CaseIterable, Codable, Sendable {
    case domingo = 1, segunda, terca, quarta, quinta, sexta, sabado

    /// Na ordem da semana do aparelho.
    static func emOrdem(_ calendar: Calendar = .current) -> [DiaSemana] {
        allCases.sorted { $0.posicao(calendar) < $1.posicao(calendar) }
    }

    private func posicao(_ calendar: Calendar) -> Int { (rawValue - calendar.firstWeekday + 7) % 7 }
}

/// Em que dia cai cada treino desta semana: os feitos, no dia em que foram
/// feitos, e os que faltam, nos dias que a pessoa escolheu, de hoje em diante.
struct CalendarioSemana: Equatable {
    /// Os dias escolhidos que ainda podem receber um treino.
    private(set) var livres: [Date]
    private(set) var feitos: [Int: Date]
    let agora: Date
    let calendar: Calendar

    /// `nil` quando a pessoa ainda não escolheu dias para todos os treinos.
    init?(
        plano: Plano, semana: SemanaTreinos, sessoes: [SessaoTreino], diasDeTreino: Set<DiaSemana>,
        agora: Date = .now, calendar: Calendar = .current
    ) {
        guard diasDeTreino.count >= plano.treinos.count,
              let intervalo = calendar.dateInterval(of: .weekOfYear, for: agora) else { return nil }
        self.agora = agora
        self.calendar = calendar

        feitos = [:]
        for sessao in sessoes {
            guard semana.diasConcluidos.contains(sessao.diaIndex), let fim = sessao.feitoEm,
                  intervalo.contains(fim), fim >= plano.comecouEm ?? .distantPast else { continue }
            feitos[sessao.diaIndex] = max(feitos[sessao.diaIndex] ?? .distantPast, fim)
        }
        let hoje = calendar.startOfDay(for: agora)
        let treinouHoje = feitos.values.contains { calendar.isDate($0, inSameDayAs: agora) }
        livres = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: intervalo.start) }.filter { dia in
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

    /// Quantos dias de hoje até `data`.
    func diasAte(_ data: Date) -> Int { distancia(agora, data) }

    func distancia(_ de: Date, _ ate: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: de), to: calendar.startOfDay(for: ate)).day ?? 0
    }

    func diaSemana(_ data: Date) -> DiaSemana {
        DiaSemana(rawValue: calendar.component(.weekday, from: data)) ?? .domingo
    }
}
