/// Resultado de uma troca de exercício: o plano já atualizado e o exercício
/// novo (com o id que ele passou a ter no plano).
struct TrocaExercicioResultado: Equatable {
    var plano: Plano
    var exercicio: Exercicio
}
