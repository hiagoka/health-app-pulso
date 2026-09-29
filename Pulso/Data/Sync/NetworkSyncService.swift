import Foundation

@MainActor
final class NetworkSyncService: SyncService {
    private let outbox: any OutboxQueue
    private let remote: any WorkoutSyncRemoteDataSource
    private let network: any NetworkMonitor
    private var isSyncing = false

    init(outbox: any OutboxQueue, remote: any WorkoutSyncRemoteDataSource, network: any NetworkMonitor) {
        self.outbox = outbox
        self.remote = remote
        self.network = network
    }

    func start() {
        network.onChange { [weak self] online in
            guard online else { return }
            Task { @MainActor in
                await self?.syncNow()
            }
        }
        network.start()
    }

    /// Percorre a fila em ordem (mais antigo primeiro). Em sucesso, remove o
    /// item. Em falha, mantém pendente, registra o erro, e segue pro
    /// próximo — um item com problema nunca trava os outros.
    func syncNow() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        guard let entries = try? await outbox.pending(), !entries.isEmpty else { return }

        for entry in entries {
            do {
                let sessao = try WorkoutJSON.decoder.decode(SessaoTreino.self, from: entry.payload)
                try await remote.sync(sessao)
                try await outbox.markSynced(entry.id)
            } catch {
                try? await outbox.recordFailure(entry.id, error: String(describing: error))
            }
        }
    }
}
