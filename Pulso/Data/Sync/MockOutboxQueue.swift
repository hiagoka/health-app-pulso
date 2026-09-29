import Foundation

/// Fila em memória, para testes e Previews.
@MainActor
final class MockOutboxQueue: OutboxQueue {
    private(set) var entries: [OutboxEntry] = []
    private(set) var syncedIds: [String] = []
    private(set) var failedIds: [String] = []

    func enqueue(sessionId: String, payload: Data) async throws {
        entries.append(OutboxEntry(sessionId: sessionId, payload: payload))
    }

    func pending() async throws -> [OutboxEntry] {
        entries.sorted { $0.createdAt < $1.createdAt }
    }

    func markSynced(_ id: String) async throws {
        entries.removeAll { $0.id == id }
        syncedIds.append(id)
    }

    func recordFailure(_ id: String, error: String) async throws {
        if let entry = entries.first(where: { $0.id == id }) {
            entry.attempts += 1
            entry.lastError = error
        }
        failedIds.append(id)
    }
}
