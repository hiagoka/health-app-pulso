import Foundation

/// Situação dos treinos do plano na semana do calendário: quais dias já foram
/// feitos, qual está em andamento e qual vem a seguir. Um dia com todos os
/// exercícios em pausa não conta.
struct SemanaTreinos: Equatable {
    var diasConcluidos: Set<Int>
    var diaEmAndamento: Int?
    /// O dia em andamento ou, sem nenhum, o primeiro ainda não feito. `nil`
    /// quando a semana está completa.
    var proximoDia: Int?
}

extension SemanaTreinos {
    init(plano: Plano, sessoes: [SessaoTreino], agora: Date = .now, calendar: Calendar = .current) {
        let dias = plano.semPausados.treinos.map(\.diaIndex).sorted()
        let concluidos = Set(sessoes.compactMap { sessao -> Int? in
            guard let fim = sessao.feitoEm,
                  calendar.isDate(fim, equalTo: agora, toGranularity: .weekOfYear),
                  fim >= plano.comecouEm ?? .distantPast
            else { return nil }
            return sessao.diaIndex
        }).intersection(dias)
        // Abrir a tela do treino já cria a sessão; só conta como em andamento
        // se alguma série foi registrada.
        let emAndamento = sessoes
            .filter { $0.emAndamento(em: agora) && !$0.registros.isEmpty && dias.contains($0.diaIndex) }
            .max { $0.iniciadaEm < $1.iniciadaEm }?
            .diaIndex

        self.init(
            diasConcluidos: concluidos,
            diaEmAndamento: emAndamento,
            proximoDia: emAndamento ?? dias.first { !concluidos.contains($0) }
        )
    }
}
