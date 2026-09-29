/// Double de Preview/teste: não observa rede de verdade, só registra chamadas.
@MainActor
final class MockSyncService: SyncService {
    private(set) var startCalled = false
    private(set) var syncNowCallCount = 0

    func start() {
        startCalled = true
    }

    func syncNow() async {
        syncNowCallCount += 1
    }
}
