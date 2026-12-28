import Foundation
import Functions

final class SupabaseGeneratePlanRemoteDataSource: GeneratePlanRemoteDataSource {
    private let client: FunctionsClient

    init(client: FunctionsClient) {
        self.client = client
    }

    func generatePlan(_ onboarding: OnboardingData) async throws -> GeneratePlanResponseDTO {
        do {
            return try await client.invoke(
                "generate-plan",
                options: FunctionInvokeOptions(body: onboarding)
            )
        } catch let error as FunctionsError {
            throw PlanoErro(functionsError: error)
        } catch let error as URLError {
            throw PlanoErro(urlError: error)
        } catch is DecodingError {
            throw PlanoErro.respostaInvalida
        } catch {
            throw PlanoErro.desconhecido
        }
    }
}
