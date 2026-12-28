/// Resultado de um pedido de geração. `reserva` é `true` quando o servidor não
/// conseguiu gerar com a IA (esgotou os retries) e devolveu um plano genérico,
/// que ignora as respostas do onboarding.
struct GeracaoPlanoResultado: Equatable {
    var plano: Plano
    var reserva: Bool
    /// `true` quando a geração grátis já tinha sido usada e o servidor devolveu o
    /// plano daquela vez, que pode não seguir as respostas de agora.
    var anterior = false
}
