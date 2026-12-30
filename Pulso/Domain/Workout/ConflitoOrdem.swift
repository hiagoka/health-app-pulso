import Foundation

/// Um músculo que descansaria pouco na ordem que a pessoa escolheu. É só um
/// aviso: quem decide é ela.
enum ConflitoOrdem: Equatable {
    /// Um treino que repete o que foi treinado hoje ou ontem.
    case recente(Treino, MusculosRepetidos)
    /// Dois treinos que ficaram um depois do outro.
    case seguidos(Treino, Treino, [Musculo])
}

extension ConflitoOrdem {
    /// Só o que a ordem nova criou: o que já é assim no plano não vira aviso.
    /// Sem calendário, supõe um treino por dia, a partir de hoje.
    /// - Parameter emAndamento: o treino aberto agora, que vem antes de todos.
    static func em(
        _ nova: [Treino], emAndamento: Treino? = nil, repetidos: [Int: MusculosRepetidos] = [:],
        calendario: CalendarioSemana? = nil
    ) -> [ConflitoOrdem] {
        func todos(_ treinos: [Treino]) -> [ConflitoOrdem] {
            Self.todos(treinos, emAndamento: emAndamento, repetidos: repetidos, calendario: calendario)
        }
        let doPlano = todos(nova.sorted { $0.diaIndex < $1.diaIndex }).map(\.dias)
        return todos(nova).filter { !doPlano.contains($0.dias) }
    }

    private static func todos(
        _ treinos: [Treino], emAndamento: Treino?, repetidos: [Int: MusculosRepetidos], calendario: CalendarioSemana?
    ) -> [ConflitoOrdem] {
        let datas = calendario?.datas(treinos.map(\.diaIndex), emAndamento: emAndamento?.diaIndex)
        var conflitos: [ConflitoOrdem] = []

        if emAndamento == nil {
            for (indice, treino) in treinos.enumerated() {
                guard let repete = repetidos[treino.diaIndex] else { continue }
                let perto = if let calendario {
                    datas?[treino.diaIndex].map { calendario.diasAte($0) <= (repete.hoje ? 1 : 0) } ?? false
                } else {
                    indice == 0
                }
                if perto { conflitos.append(.recente(treino, repete)) }
            }
        }

        let fila = (emAndamento.map { [$0] } ?? []) + treinos
        for (um, outro) in zip(fila, fila.dropFirst()) {
            if let calendario {
                guard let de = datas?[um.diaIndex], let ate = datas?[outro.diaIndex],
                      calendario.distancia(de, ate) <= 1 else { continue }
            }
            let iguais = um.musculos.intersection(outro.musculos)
            if !iguais.isEmpty { conflitos.append(.seguidos(um, outro, Musculo.allCases.filter(iguais.contains))) }
        }
        return conflitos
    }

    /// Quem está no conflito, em qualquer ordem.
    private var dias: Set<Int> {
        switch self {
        case .recente(let treino, _): [treino.diaIndex]
        case .seguidos(let um, let outro, _): [um.diaIndex, outro.diaIndex]
        }
    }
}
