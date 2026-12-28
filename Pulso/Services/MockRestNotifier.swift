import Foundation

/// Só anota os pedidos, para Previews e testes.
@MainActor
final class MockRestNotifier: RestNotifier {
    private(set) var agendado: (terminaEm: Date, mensagem: String)?
    private(set) var cancelamentos = 0

    func agendar(terminaEm: Date, mensagem: String) {
        agendado = (terminaEm, mensagem)
    }

    func cancelar() {
        agendado = nil
        cancelamentos += 1
    }

    func limparEntregues() {}
}
