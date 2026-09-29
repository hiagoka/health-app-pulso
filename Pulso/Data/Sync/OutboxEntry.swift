import Foundation
import SwiftData

/// Um item pendente da fila outbox: a foto de uma `SessaoTreino` num
/// momento, esperando pra ser enviada. Cada mutação da sessão (nova série,
/// conclusão) enfileira uma entrada nova com o estado completo até ali —
/// mais simples que fazer diff, e o upsert do lado do servidor é idempotente
/// por id, então entradas antigas da mesma sessão só ficam redundantes, não
/// incorretas.
@Model
final class OutboxEntry {
    @Attribute(.unique) var id: String
    var sessionId: String
    var payload: Data
    var createdAt: Date
    var attempts: Int
    var lastError: String?

    init(sessionId: String, payload: Data, createdAt: Date = .now) {
        id = UUID().uuidString
        self.sessionId = sessionId
        self.payload = payload
        self.createdAt = createdAt
        attempts = 0
        lastError = nil
    }
}
