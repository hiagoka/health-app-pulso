import Foundation

@MainActor
final class NetworkSyncService: SyncService {
    private let outbox: any OutboxQueue
    private let remote: any WorkoutSyncRemoteDataSource
    private let network: any NetworkMonitor
    private var isSyncing = false
    /// Alguém pediu sincronização com outra em andamento: a fila pode ter
    /// ganhado uma foto que a passada atual não leu, então roda mais uma.
    private var needsAnotherPass = false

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

    func syncNow() async {
        guard !isSyncing else {
            needsAnotherPass = true
            return
        }
        isSyncing = true
        defer { isSyncing = false }

        repeat {
            needsAnotherPass = false
            await drain()
        } while needsAnotherPass
    }

    /// Envia só a foto mais nova de cada sessão: ela já contém as anteriores,
    /// e reenviar uma antiga depois dela desfaria o treino no servidor. Em
    /// sucesso, remove a enviada e as mais antigas da mesma sessão. Em falha,
    /// mantém tudo pendente, registra o erro e segue pra próxima sessão.
    private func drain() async {
        guard let entries = try? await outbox.pending() else { return }

        for fotos in Dictionary(grouping: entries, by: \.sessionId).values {
            guard let maisNova = fotos.last else { continue }
            do {
                let sessao = try WorkoutJSON.decoder.decode(SessaoTreino.self, from: maisNova.payload)
                try await remote.sync(sessao)
                // Da mais antiga pra mais nova: se parar no meio, a que sobra é a mais nova.
                for id in fotos.map(\.id) {
                    try await outbox.markSynced(id)
                }
            } catch {
                try? await outbox.recordFailure(maisNova.id, error: String(describing: error))
            }
        }
    }
}
