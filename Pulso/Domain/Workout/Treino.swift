struct Treino: Codable, Equatable, Hashable, Identifiable {
    var diaIndex: Int
    var foco: String
    var exercicios: [Exercicio]

    var id: Int { diaIndex }
}
