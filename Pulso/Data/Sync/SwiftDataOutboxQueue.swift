import Foundation
import SwiftData

@MainActor
final class SwiftDataOutboxQueue: OutboxQueue {
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func enqueue(sessionId: String, payload: Data) async throws {
        context.insert(OutboxEntry(sessionId: sessionId, payload: payload))
        try context.save()
    }

    func pending() async throws -> [OutboxEntry] {
        var descriptor = FetchDescriptor<OutboxEntry>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        descriptor.predicate = nil
        return try context.fetch(descriptor)
    }

    func markSynced(_ id: String) async throws {
        guard let entry = try find(id) else { return }
        context.delete(entry)
        try context.save()
    }

    func recordFailure(_ id: String, error: String) async throws {
        guard let entry = try find(id) else { return }
        entry.attempts += 1
        entry.lastError = error
        try context.save()
    }

    private func find(_ id: String) throws -> OutboxEntry? {
        var descriptor = FetchDescriptor<OutboxEntry>()
        descriptor.predicate = #Predicate { $0.id == id }
        return try context.fetch(descriptor).first
    }
}
