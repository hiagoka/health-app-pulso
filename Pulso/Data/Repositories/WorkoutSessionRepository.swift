@MainActor
protocol WorkoutSessionRepository {
    /// Sessão em andamento (ainda sem `concluidaEm`) pro dia, se houver —
    /// pra retomar um treino iniciado antes. Ignora as abandonadas (ver
    /// `SessaoTreino.validadeEmAndamento`).
    func activeSession(diaIndex: Int) async throws -> SessaoTreino?
    func start(diaIndex: Int) async throws -> SessaoTreino
    /// Adiciona (ou substitui, se já existir uma com o mesmo `numero` e
    /// `exercicioId`) um registro de série. Grava local e enfileira na
    /// outbox antes de devolver.
    func logSerie(_ registro: RegistroSerie, in sessionId: String) async throws -> SessaoTreino
    func completeSession(_ sessionId: String) async throws -> SessaoTreino
    /// Sessões concluídas, mais recentes primeiro — histórico.
    func recentSessions(limit: Int) async throws -> [SessaoTreino]
}
