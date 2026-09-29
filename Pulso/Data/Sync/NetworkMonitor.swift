import Network

/// Fronteira de conectividade. `NetworkSyncService` só conhece este
/// protocolo, nunca `NWPathMonitor` diretamente — é o que permite testar a
/// lógica de "reconectou, drena a fila" sem rede de verdade.
protocol NetworkMonitor: Sendable {
    /// Chamado toda vez que a conectividade muda. `true` quando há conexão.
    /// Substitui qualquer handler anterior.
    func onChange(_ handler: @escaping @Sendable (Bool) -> Void)
    func start()
    func stop()
}

/// Implementação real, sobre `NWPathMonitor`.
final class PathNetworkMonitor: NetworkMonitor, @unchecked Sendable {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "pulso.sync.network-monitor")
    private var handler: (@Sendable (Bool) -> Void)?

    func onChange(_ handler: @escaping @Sendable (Bool) -> Void) {
        self.handler = handler
    }

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.handler?(path.status == .satisfied)
        }
        monitor.start(queue: queue)
    }

    func stop() {
        monitor.cancel()
    }
}
