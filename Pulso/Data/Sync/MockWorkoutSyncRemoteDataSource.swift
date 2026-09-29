/// Double de teste/Preview: sempre bem-sucedido por padrão, ou falha com o
/// erro configurado em `failWith`.
final class MockWorkoutSyncRemoteDataSource: WorkoutSyncRemoteDataSource, @unchecked Sendable {
    var failWith: (any Error)?
    private(set) var synced: [SessaoTreino] = []

    func sync(_ sessao: SessaoTreino) async throws {
        if let failWith { throw failWith }
        synced.append(sessao)
    }
}
