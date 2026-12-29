import Foundation

/// O que um ajuste mudou em um exercício do plano.
struct MudancaExercicio: Equatable, Identifiable {
    enum Tipo: Equatable {
        /// Saiu dos treinos por causa de uma dor.
        case pausa
        case troca(anterior: String)
        case carga(de: Double, para: Double)
        case series(de: Int, para: Int)
        case repeticoes(de: String, para: String)
    }

    var id: String
    var nome: String
    var tipo: Tipo
}

extension Plano {
    /// O que mudou de `anterior` para este plano: primeiro as pausas, depois o
    /// resto, na ordem dos treinos. O
    /// ajuste mantém o dia e a posição dos exercícios, então é por eles que os
    /// dois planos se comparam. Numa troca, só ela conta: a carga é de outro
    /// exercício.
    func mudancas(desde anterior: Plano) -> [MudancaExercicio] {
        let todas = treinos.sorted { $0.diaIndex < $1.diaIndex }.flatMap { treino -> [MudancaExercicio] in
            guard let antes = anterior.treinos.first(where: { $0.diaIndex == treino.diaIndex }) else { return [] }
            return treino.exercicios.sorted { $0.ordem < $1.ordem }.compactMap { exercicio in
                guard let velho = antes.exercicios.first(where: { $0.ordem == exercicio.ordem }),
                      let tipo = exercicio.mudanca(desde: velho)
                else { return nil }
                return MudancaExercicio(id: "\(treino.diaIndex)-\(exercicio.ordem)", nome: exercicio.nome, tipo: tipo)
            }
        }
        return todas.filter { $0.tipo == .pausa } + todas.filter { $0.tipo != .pausa }
    }
}

private extension Exercicio {
    func mudanca(desde velho: Exercicio) -> MudancaExercicio.Tipo? {
        if pausado, !velho.pausado { return .pausa }
        if nome != velho.nome { return .troca(anterior: velho.nome) }
        if cargaAlvoKg != velho.cargaAlvoKg { return .carga(de: velho.cargaAlvoKg, para: cargaAlvoKg) }
        if series != velho.series { return .series(de: velho.series, para: series) }
        if repsAlvo != velho.repsAlvo { return .repeticoes(de: velho.repsAlvo, para: repsAlvo) }
        return nil
    }
}
