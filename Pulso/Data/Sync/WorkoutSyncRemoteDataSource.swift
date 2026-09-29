/// Fronteira com a Edge Function `sync-workout-logs`. `SyncService` só
/// depende deste protocolo, nunca do `FunctionsClient` diretamente.
protocol WorkoutSyncRemoteDataSource: Sendable {
    func sync(_ sessao: SessaoTreino) async throws
}
