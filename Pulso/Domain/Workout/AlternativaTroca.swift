/// Uma opção para o lugar de um exercício, ainda fora do plano.
struct AlternativaTroca: Equatable, Identifiable {
    var exercicio: Exercicio
    /// O músculo da opção, quando não é o mesmo do exercício original.
    var outroMusculo: Musculo?

    var id: String { exercicio.id }
}

/// Os mesmos valores de `MusculoSchema`, no servidor.
enum Musculo: String, CaseIterable {
    case peito, costas, ombros, biceps, triceps, quadriceps, posterior, gluteos, panturrilha, abdomen
    case corpoTodo = "corpo_todo"
}
