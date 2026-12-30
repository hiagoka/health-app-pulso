import Foundation

/// Situação dos treinos do plano na semana do calendário: quais dias já foram
/// feitos, qual está em andamento e qual vem a seguir. Um dia com todos os
/// exercícios em pausa não conta.
struct SemanaTreinos: Equatable {
    var diasConcluidos: Set<Int>
    var diaEmAndamento: Int?
    /// O dia em andamento ou, sem nenhum, o escolhido pela pessoa ou o primeiro
    /// ainda não feito. `nil` quando a semana está completa.
    var proximoDia: Int?
}

/// O treino que a pessoa quis fazer antes dos outros. Vale só na semana em que
/// foi escolhido.
struct EscolhaTreino: Codable, Equatable {
    var diaIndex: Int
    var em: Date
}

extension SemanaTreinos {
    init(
        plano: Plano, sessoes: [SessaoTreino], escolha: EscolhaTreino? = nil,
        agora: Date = .now, calendar: Calendar = .current
    ) {
        let dias = plano.semPausados.treinos.map(\.diaIndex).sorted()
        func valeNaSemana(_ data: Date) -> Bool {
            calendar.isDate(data, equalTo: agora, toGranularity: .weekOfYear) && data >= plano.comecouEm ?? .distantPast
        }
        let concluidos = Set(sessoes.compactMap { sessao -> Int? in
            guard let fim = sessao.feitoEm, valeNaSemana(fim) else { return nil }
            return sessao.diaIndex
        }).intersection(dias)
        // Abrir a tela do treino já cria a sessão; só conta como em andamento
        // se alguma série foi registrada.
        let emAndamento = sessoes
            .filter { $0.emAndamento(em: agora) && !$0.registros.isEmpty && dias.contains($0.diaIndex) }
            .max { $0.iniciadaEm < $1.iniciadaEm }?
            .diaIndex

        let faltam = dias.filter { !concluidos.contains($0) }
        let escolhido = escolha.flatMap { valeNaSemana($0.em) && faltam.contains($0.diaIndex) ? $0.diaIndex : nil }

        self.init(
            diasConcluidos: concluidos,
            diaEmAndamento: emAndamento,
            proximoDia: emAndamento ?? escolhido ?? faltam.first
        )
    }
}
