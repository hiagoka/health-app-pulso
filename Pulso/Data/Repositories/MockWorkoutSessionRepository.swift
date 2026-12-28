import Foundation

/// Implementação em memória, para Previews e testes de Feature.
@MainActor
final class MockWorkoutSessionRepository: WorkoutSessionRepository {
    private var sessions: [String: SessaoTreino] = [:]
    var startResult: SessaoTreino?

    init(active: SessaoTreino? = nil, concluidas: [SessaoTreino] = []) {
        if let active { sessions[active.id] = active }
        for sessao in concluidas { sessions[sessao.id] = sessao }
    }

    func activeSession(diaIndex: Int) async throws -> SessaoTreino? {
        sessions.values.first { $0.diaIndex == diaIndex && $0.emAndamento() }
    }

    func start(diaIndex: Int) async throws -> SessaoTreino {
        if let existing = try await activeSession(diaIndex: diaIndex) { return existing }
        let sessao = startResult ?? SessaoTreino(
            id: UUID().uuidString, diaIndex: diaIndex, iniciadaEm: .now,
            concluidaEm: nil, registros: []
        )
        sessions[sessao.id] = sessao
        return sessao
    }

    func logSerie(_ registro: RegistroSerie, in sessionId: String) async throws -> SessaoTreino {
        guard var sessao = sessions[sessionId] else { throw WorkoutSessionError.sessionNotFound }
        if let index = sessao.registros.firstIndex(where: {
            $0.exercicioId == registro.exercicioId && $0.numero == registro.numero
        }) {
            sessao.registros[index] = registro
        } else {
            sessao.registros.append(registro)
        }
        sessions[sessionId] = sessao
        return sessao
    }

    func completeSession(_ sessionId: String) async throws -> SessaoTreino {
        guard var sessao = sessions[sessionId] else { throw WorkoutSessionError.sessionNotFound }
        sessao.concluidaEm = .now
        sessions[sessionId] = sessao
        return sessao
    }

    func recentSessions(limit: Int) async throws -> [SessaoTreino] {
        Array(sessions.values.filter(\.concluida).sorted { ($0.concluidaEm ?? .distantPast) > ($1.concluidaEm ?? .distantPast) }.prefix(limit))
    }
}
