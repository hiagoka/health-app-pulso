import Foundation
import Functions

final class SupabaseAdjustPlanRemoteDataSource: AdjustPlanRemoteDataSource {
    private let client: FunctionsClient
    /// Identifica o usuário pro backend checar o entitlement, igual ao
    /// `generate-plan` — ver `AppUserID.swift`.
    private let appUserID: String

    init(client: FunctionsClient, appUserID: String) {
        self.client = client
        self.appUserID = appUserID
    }

    func adjustPlan(_ request: AdjustPlanRequestDTO) async throws -> GeneratePlanResponseDTO {
        do {
            return try await client.invoke(
                "adjust-plan",
                options: FunctionInvokeOptions(headers: ["x-pulso-user-id": appUserID], body: request)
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
