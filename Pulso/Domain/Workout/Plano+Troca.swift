extension Plano {
    /// Troca o exercício `exercicioId` por `novo`, mantendo a posição (`ordem`)
    /// do original. `nil` se nenhum exercício do plano tem esse id.
    func substituindo(exercicioId: String, por novo: Exercicio) -> Plano? {
        var copia = self
        for indiceTreino in copia.treinos.indices {
            guard let indice = copia.treinos[indiceTreino].exercicios.firstIndex(where: { $0.id == exercicioId })
            else { continue }
            var substituto = novo
            substituto.ordem = copia.treinos[indiceTreino].exercicios[indice].ordem
            copia.treinos[indiceTreino].exercicios[indice] = substituto
            return copia
        }
        return nil
    }
}
