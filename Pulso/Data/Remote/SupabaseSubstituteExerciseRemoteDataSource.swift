import Foundation
import Functions

final class SupabaseSubstituteExerciseRemoteDataSource: SubstituteExerciseRemoteDataSource {
    private let client: FunctionsClient

    init(client: FunctionsClient) {
        self.client = client
    }

    func substituteExercise(_ request: SubstituteExerciseRequestDTO) async throws -> SubstituteExerciseResponseDTO {
        do {
            return try await client.invoke(
                "substitute-exercise",
                options: FunctionInvokeOptions(body: request)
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
