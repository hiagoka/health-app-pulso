/// Resumo de um dia do plano. `exercicios` fica vazio quando o dia não foi
/// concluído na semana.
struct ResumoDia: Equatable {
    var diaIndex: Int
    var concluido: Bool
    var exercicios: [ResumoExercicio]
}
