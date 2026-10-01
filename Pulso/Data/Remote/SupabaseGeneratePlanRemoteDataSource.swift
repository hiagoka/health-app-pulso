import Foundation
import Functions

final class SupabaseGeneratePlanRemoteDataSource: GeneratePlanRemoteDataSource {
    private let client: FunctionsClient
    /// Identifica o usuário pro backend checar o entitlement — ver
    /// `AppUserID.swift` e `supabase/functions/generate-plan/handler.ts`.
    private let appUserID: String

    init(client: FunctionsClient, appUserID: String) {
        self.client = client
        self.appUserID = appUserID
    }

    func generatePlan(_ onboarding: OnboardingData) async throws -> GeneratePlanResponseDTO {
        do {
            return try await client.invoke(
                "generate-plan",
                options: FunctionInvokeOptions(headers: ["x-pulso-user-id": appUserID], body: onboarding)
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
