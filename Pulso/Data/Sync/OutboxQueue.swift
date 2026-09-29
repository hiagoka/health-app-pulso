import Foundation

/// A fila outbox em si: enfileirar, listar pendentes, e marcar o resultado
/// de uma tentativa de sincronização. Não sabe nada sobre rede nem sobre
/// Supabase — isso é `SyncService`.
@MainActor
protocol OutboxQueue {
    func enqueue(sessionId: String, payload: Data) async throws
    /// Pendentes, mais antigos primeiro.
    func pending() async throws -> [OutboxEntry]
    func markSynced(_ id: String) async throws
    func recordFailure(_ id: String, error: String) async throws
}
