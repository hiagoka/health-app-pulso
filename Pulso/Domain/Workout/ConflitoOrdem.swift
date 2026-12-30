/// Um músculo que descansaria pouco na ordem que a pessoa escolheu. É só um
/// aviso: quem decide é ela.
enum ConflitoOrdem: Equatable {
    /// O primeiro da lista repete o que foi treinado hoje ou ontem.
    case recente(Treino, MusculosRepetidos)
    /// Dois treinos que ficaram um depois do outro.
    case seguidos(Treino, Treino, [Musculo])
}

extension ConflitoOrdem {
    /// Só o que a ordem nova criou: o que já é assim no plano não vira aviso.
    /// - Parameter emAndamento: o treino aberto agora, que vem antes de todos.
    static func em(
        _ nova: [Treino], emAndamento: Treino? = nil, repetidos: [Int: MusculosRepetidos] = [:]
    ) -> [ConflitoOrdem] {
        let doPlano = nova.sorted { $0.diaIndex < $1.diaIndex }
        var conflitos: [ConflitoOrdem] = []

        if emAndamento == nil, let primeiro = nova.first, primeiro != doPlano.first,
           let repete = repetidos[primeiro.diaIndex] {
            conflitos.append(.recente(primeiro, repete))
        }

        let antes = emAndamento.map { [$0] } ?? []
        let seguidosNoPlano = Set(pares(antes + doPlano).map { Set([$0.diaIndex, $1.diaIndex]) })
        for (um, outro) in pares(antes + nova) where !seguidosNoPlano.contains([um.diaIndex, outro.diaIndex]) {
            let iguais = um.musculos.intersection(outro.musculos)
            if !iguais.isEmpty { conflitos.append(.seguidos(um, outro, Musculo.allCases.filter(iguais.contains))) }
        }
        return conflitos
    }

    private static func pares(_ treinos: [Treino]) -> [(Treino, Treino)] {
        Array(zip(treinos, treinos.dropFirst()))
    }
}
