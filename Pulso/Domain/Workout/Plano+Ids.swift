extension Plano {
    /// O servidor não devolve ids de exercício, então o mapeamento cria novos.
    /// Num ajuste, um exercício que continua no mesmo dia com o mesmo nome
    /// mantém o id antigo: preserva o vínculo com séries já registradas e com
    /// uma sessão em andamento.
    func reaproveitandoIds(de anterior: Plano) -> Plano {
        var copia = self
        for indiceTreino in copia.treinos.indices {
            let diaIndex = copia.treinos[indiceTreino].diaIndex
            guard let treinoAnterior = anterior.treinos.first(where: { $0.diaIndex == diaIndex }) else { continue }
            let idsPorNome = Dictionary(
                treinoAnterior.exercicios.map { ($0.nome, $0.id) },
                uniquingKeysWith: { primeiro, _ in primeiro }
            )
            for indiceExercicio in copia.treinos[indiceTreino].exercicios.indices {
                let nome = copia.treinos[indiceTreino].exercicios[indiceExercicio].nome
                if let id = idsPorNome[nome] {
                    copia.treinos[indiceTreino].exercicios[indiceExercicio].id = id
                }
            }
        }
        return copia
    }
}
