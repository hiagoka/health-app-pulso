import Foundation
import Functions

final class SupabaseSubstituteExerciseRemoteDataSource: SubstituteExerciseRemoteDataSource {
    private let client: FunctionsClient
    /// Identifica o usuário pro backend checar o entitlement — ver `AppUserID.swift`.
    private let appUserID: String

    init(client: FunctionsClient, appUserID: String) {
        self.client = client
        self.appUserID = appUserID
    }

    func substituteExercise(_ request: SubstituteExerciseRequestDTO) async throws -> SubstituteExerciseResponseDTO {
        do {
            return try await client.invoke(
                "substitute-exercise",
                options: FunctionInvokeOptions(headers: ["x-pulso-user-id": appUserID], body: request)
            )
        } catch let error as FunctionsError {
            throw TrocaExercicioErro(functionsError: error)
        } catch let error as URLError {
            throw TrocaExercicioErro(urlError: error)
        } catch is DecodingError {
            throw TrocaExercicioErro.respostaInvalida
        } catch {
            throw TrocaExercicioErro.desconhecido
        }
    }
}
