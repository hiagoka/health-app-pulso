import Foundation

/// Os treinos que faltam, cada um no seu dia, e o que acontece quando a pessoa
/// muda alguma coisa. Nada disso altera o plano.
struct OrganizacaoSemana: Equatable {
    /// O que uma mudança guarda, e os conflitos que ela criaria.
    struct Mudanca: Equatable {
        var ordem: [Treino]
        var dias: Set<DiaSemana>
        var conflitos: [ConflitoOrdem]
    }

    /// Na ordem em que serão feitos, sem o que está em andamento.
    let faltam: [Treino]
    let emAndamento: Treino?
    let repetidos: [Int: MusculosRepetidos]
    let calendario: CalendarioSemana

    init(plano: Plano, semana: SemanaTreinos, calendario: CalendarioSemana, repetidos: [Int: MusculosRepetidos] = [:]) {
        let treinos = plano.semPausados.treinos
        faltam = semana.emOrdem(treinos.map(\.diaIndex))
            .filter { !semana.diasConcluidos.contains($0) && $0 != semana.diaEmAndamento }
            .compactMap { dia in treinos.first { $0.diaIndex == dia } }
        emAndamento = treinos.first { $0.diaIndex == semana.diaEmAndamento }
        self.repetidos = repetidos
        self.calendario = calendario
    }

    private var datas: [Int: Date] {
        calendario.datas(faltam.map(\.diaIndex), emAndamento: emAndamento?.diaIndex)
    }

    func data(de treino: Treino) -> Date? { datas[treino.diaIndex] }

    /// O treino por fazer neste dia.
    func treino(em data: Date) -> Treino? {
        let datas = datas
        return ([emAndamento].compactMap(\.self) + faltam).first { datas[$0.diaIndex] == data }
    }

    var semDia: [Treino] {
        let datas = datas
        return faltam.filter { datas[$0.diaIndex] == nil }
    }

    /// Dias de hoje em diante que ainda não são de treino.
    var diasVagos: [Date] {
        calendario.dias.filter {
            calendario.diasAte($0) >= 0 && !calendario.ehDeTreino($0) && !calendario.treinou(em: $0) && treino(em: $0) == nil
        }
    }

    /// Os dois treinos trocam de dia.
    func trocar(_ um: Treino, com outro: Treino) -> Mudanca {
        var ordem = faltam
        if let i = ordem.firstIndex(of: um), let j = ordem.firstIndex(of: outro) { ordem.swapAt(i, j) }
        return mudanca(ordem: ordem, dias: calendario.diasDeTreino)
    }

    /// O dia passa a ser de treino, em todas as semanas. Nesta, recebe `treino` ou
    /// o primeiro que estava sem dia, e os outros ficam onde estão.
    func treinar(em data: Date, com treino: Treino? = nil) -> Mudanca {
        var novo = calendario
        // Sem nada marcado, o próximo treino estava em hoje: ele continua lá.
        if novo.diasDeTreino.isEmpty, let hoje = novo.livres.first { novo.diasDeTreino.insert(novo.diaSemana(hoje)) }
        novo.diasDeTreino.insert(novo.diaSemana(data))

        var ordem = faltam
        let livres = novo.livres.filter { emAndamento == nil || novo.diasAte($0) > 0 }
        if let lugar = livres.firstIndex(of: data), let treino = treino ?? semDia.first {
            ordem.removeAll { $0 == treino }
            ordem.insert(treino, at: min(lugar, ordem.count))
        }
        return mudanca(ordem: ordem, dias: novo.diasDeTreino)
    }

    /// O dia deixa de ser de treino, em todas as semanas.
    func descansar(em data: Date) -> Mudanca {
        mudanca(ordem: faltam, dias: calendario.diasDeTreino.subtracting([calendario.diaSemana(data)]))
    }

    private func mudanca(ordem: [Treino], dias: Set<DiaSemana>) -> Mudanca {
        var novo = calendario
        novo.diasDeTreino = dias
        // O que já estava assim a pessoa já aceitou.
        let antes = conflitos(faltam, calendario)
        return Mudanca(ordem: ordem, dias: dias, conflitos: conflitos(ordem, novo).filter { !antes.contains($0) })
    }

    private func conflitos(_ ordem: [Treino], _ calendario: CalendarioSemana) -> [ConflitoOrdem] {
        ConflitoOrdem.em(ordem, emAndamento: emAndamento, repetidos: repetidos, calendario: calendario)
    }
}
