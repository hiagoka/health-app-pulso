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
    /// A ordem que a pessoa deu aos dias. Vazia, vale a do plano.
    var ordem: [Int] = []
}

/// A ordem que a pessoa deu aos treinos que faltavam. Vale só na semana em que
/// foi escolhida.
struct OrdemSemana: Codable, Equatable {
    var dias: [Int]
    var em: Date
}

extension SemanaTreinos {
    init(
        plano: Plano, sessoes: [SessaoTreino], ordem: OrdemSemana? = nil,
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

        let ordem = ordem.flatMap { valeNaSemana($0.em) ? $0.dias : nil } ?? []
        let faltam = Self.ordenar(dias.filter { !concluidos.contains($0) }, por: ordem)

        self.init(
            diasConcluidos: concluidos,
            diaEmAndamento: emAndamento,
            proximoDia: emAndamento ?? faltam.first,
            ordem: ordem
        )
    }

    /// Os dias na ordem da pessoa. O que ela não ordenou vem depois, como no plano.
    func emOrdem(_ dias: [Int]) -> [Int] { Self.ordenar(dias, por: ordem) }

    private static func ordenar(_ dias: [Int], por ordem: [Int]) -> [Int] {
        ordem.filter(dias.contains) + dias.sorted().filter { !ordem.contains($0) }
    }
}
