/// Resultado de um pedido de geração. `reserva` é `true` quando o servidor não
/// conseguiu gerar com a IA (esgotou os retries) e devolveu um plano genérico,
/// que ignora as respostas do onboarding.
struct GeracaoPlanoResultado: Equatable {
    var plano: Plano
    var reserva: Bool
}
