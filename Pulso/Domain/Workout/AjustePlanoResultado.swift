/// Resultado de um pedido de ajuste. `ajustado` é `false` quando o servidor
/// não conseguiu ajustar (esgotou os retries) e devolveu o plano atual sem
/// mudanças: `plano` é então o mesmo que foi enviado. `dor` diz que o usuário
/// falou de dor, mesmo que nenhum exercício tenha sido pausado.
struct AjustePlanoResultado: Equatable {
    var plano: Plano
    var ajustado: Bool
    var dor = false
}
