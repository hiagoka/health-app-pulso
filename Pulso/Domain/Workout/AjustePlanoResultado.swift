/// Resultado de um pedido de ajuste. `ajustado` é `false` quando o servidor
/// não conseguiu ajustar (esgotou os retries) e devolveu o plano atual sem
/// mudanças: `plano` é então o mesmo que foi enviado.
struct AjustePlanoResultado: Equatable {
    var plano: Plano
    var ajustado: Bool
}
