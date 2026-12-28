import Foundation
import SwiftData

@MainActor
final class SwiftDataWorkoutSessionRepository: WorkoutSessionRepository {
    private let modelContainer: ModelContainer
    private let outbox: any OutboxQueue
    /// Cutucado (fire-and-forget) depois de cada `enqueue`. `NWPathMonitor`
    /// só chama `SyncService` de novo numa MUDANÇA de conectividade — sem
    /// isso, gravar uma série com o Wi-Fi já ligado o dia inteiro nunca
    /// dispararia sync nenhum, porque não há transição de rede pra reagir.
    private let syncService: (any SyncService)?
    private var context: ModelContext { modelContainer.mainContext }

    init(modelContainer: ModelContainer, outbox: any OutboxQueue, syncService: (any SyncService)? = nil) {
        self.modelContainer = modelContainer
        self.outbox = outbox
        self.syncService = syncService
    }

    func activeSession(diaIndex: Int) async throws -> SessaoTreino? {
        var descriptor = FetchDescriptor<WorkoutSessionRecord>(
            sortBy: [SortDescriptor(\.iniciadaEm, order: .reverse)]
        )
        descriptor.predicate = #Predicate { $0.diaIndex == diaIndex && $0.concluidaEm == nil }
        return try context.fetch(descriptor).first.map { $0.toDomain() }.flatMap { $0.emAndamento() ? $0 : nil }
    }

    func start(diaIndex: Int) async throws -> SessaoTreino {
        if let existing = try await activeSession(diaIndex: diaIndex) {
            return existing
        }
        let sessao = SessaoTreino(
            id: UUID().uuidString, diaIndex: diaIndex, iniciadaEm: .now,
            concluidaEm: nil, registros: []
        )
        context.insert(WorkoutSessionRecord(from: sessao))
        try context.save()
        try await enqueue(sessao)
        return sessao
    }

    func logSerie(_ registro: RegistroSerie, in sessionId: String) async throws -> SessaoTreino {
        guard let record = try find(sessionId) else { throw WorkoutSessionError.sessionNotFound }
        var registros = record.registros
        if let index = registros.firstIndex(where: {
            $0.exercicioId == registro.exercicioId && $0.numero == registro.numero
        }) {
            registros[index] = registro
        } else {
            registros.append(registro)
        }
        var sessao = record.toDomain()
        sessao.registros = registros
        record.update(from: sessao)
        try context.save()
        try await enqueue(sessao)
        return sessao
    }

    func completeSession(_ sessionId: String) async throws -> SessaoTreino {
        guard let record = try find(sessionId) else { throw WorkoutSessionError.sessionNotFound }
        var sessao = record.toDomain()
        sessao.concluidaEm = .now
        record.update(from: sessao)
        try context.save()
        try await enqueue(sessao)
        return sessao
    }

    func recentSessions(limit: Int) async throws -> [SessaoTreino] {
        var descriptor = FetchDescriptor<WorkoutSessionRecord>(
            sortBy: [SortDescriptor(\.concluidaEm, order: .reverse)]
        )
        descriptor.predicate = #Predicate { $0.concluidaEm != nil }
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor).map { $0.toDomain() }
    }

    private func find(_ sessionId: String) throws -> WorkoutSessionRecord? {
        var descriptor = FetchDescriptor<WorkoutSessionRecord>()
        descriptor.predicate = #Predicate { $0.id == sessionId }
        return try context.fetch(descriptor).first
    }

    private func enqueue(_ sessao: SessaoTreino) async throws {
        let payload = try WorkoutJSON.encoder.encode(sessao)
        try await outbox.enqueue(sessionId: sessao.id, payload: payload)
        if let syncService {
            Task { await syncService.syncNow() }
        }
    }
}
