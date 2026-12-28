import Foundation
import Functions

final class SupabaseWorkoutSyncRemoteDataSource: WorkoutSyncRemoteDataSource {
    private let client: FunctionsClient

    init(client: FunctionsClient) {
        self.client = client
    }

    func sync(_ sessao: SessaoTreino) async throws {
        do {
            try await client.invoke(
                "sync-workout-logs",
                options: FunctionInvokeOptions(body: sessao, encoder: WorkoutJSON.encoder)
            )
        } catch let error as FunctionsError {
            throw WorkoutSyncError(functionsError: error)
        } catch let error as URLError {
            throw WorkoutSyncError(urlError: error)
        } catch {
            throw WorkoutSyncError.desconhecido
        }
    }
}
