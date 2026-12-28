import Foundation

/// Avisa que o descanso acabou quando o app não está na tela: com o iPhone
/// bloqueado, o contador do app para de rodar.
@MainActor
protocol RestNotifier {
    /// Agenda o aviso, no lugar de qualquer outro que esteja esperando.
    func agendar(terminaEm: Date, mensagem: String)
    /// O descanso não vale mais: a pessoa pulou, saiu ou concluiu o treino.
    func cancelar()
    /// Tira da tela bloqueada o aviso que já apareceu.
    func limparEntregues()
}
