import Foundation
import Functions

final class SupabaseAdjustPlanRemoteDataSource: AdjustPlanRemoteDataSource {
    private let client: FunctionsClient

    init(client: FunctionsClient) {
        self.client = client
    }

    func adjustPlan(_ request: AdjustPlanRequestDTO) async throws -> GeneratePlanResponseDTO {
        do {
            return try await client.invoke(
                "adjust-plan",
                options: FunctionInvokeOptions(body: request)
            )
        } catch let error as FunctionsError {
            throw AjusteErro(functionsError: error)
        } catch let error as URLError {
            throw AjusteErro(urlError: error)
        } catch is DecodingError {
            throw AjusteErro.respostaInvalida
        } catch {
            throw AjusteErro.desconhecido
        }
    }
}
