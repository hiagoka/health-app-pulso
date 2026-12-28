import Foundation
import Functions

final class SupabaseWorkoutSyncRemoteDataSource: WorkoutSyncRemoteDataSource {
    private let client: FunctionsClient
    /// Dono dos treinos no servidor — ver `AppUserID.swift`.
    private let appUserID: String

    init(client: FunctionsClient, appUserID: String) {
        self.client = client
        self.appUserID = appUserID
    }

    func sync(_ sessao: SessaoTreino) async throws {
        do {
            try await client.invoke(
                "sync-workout-logs",
                options: FunctionInvokeOptions(
                    headers: ["x-pulso-user-id": appUserID], body: sessao, encoder: WorkoutJSON.encoder
                )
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
