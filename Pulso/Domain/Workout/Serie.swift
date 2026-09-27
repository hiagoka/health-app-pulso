/// Uma série planejada de um exercício. A IA não devolve séries individuais,
/// só a contagem (`Exercicio.series`) e o alvo comum a todas — esta struct
/// existe para a tela de execução do treino enumerar cada uma.
struct Serie: Equatable, Identifiable {
    var numero: Int
    var repsAlvo: String
    var cargaAlvoKg: Double

    var id: Int { numero }
}
