/// Double de teste: conectividade disparada manualmente via `simulate`.
final class MockNetworkMonitor: NetworkMonitor, @unchecked Sendable {
    private(set) var startCalled = false
    private var handler: (@Sendable (Bool) -> Void)?

    func onChange(_ handler: @escaping @Sendable (Bool) -> Void) {
        self.handler = handler
    }

    func start() {
        startCalled = true
    }

    func stop() {}

    func simulate(online: Bool) {
        handler?(online)
    }
}
