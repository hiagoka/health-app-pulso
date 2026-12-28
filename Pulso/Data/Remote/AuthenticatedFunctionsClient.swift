import Auth
import Foundation
import Functions

extension FunctionsClient {
    /// Cliente que manda o token da pessoa em toda chamada. É ele que diz ao
    /// servidor quem está perguntando.
    static func authenticated(
        url: URL,
        anonKey: String,
        identityService: any IdentityService,
        transport: @escaping FetchHandler = { try await URLSession.shared.data(for: $0) }
    ) -> FunctionsClient {
        FunctionsClient(url: url, headers: ["apikey": anonKey], fetch: { request in
            var request = request
            let token = try await accessToken(from: identityService)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            return try await transport(request)
        })
    }

    /// Uma recusa do servidor de login chega às telas como qualquer outra falha
    /// de servidor.
    private static func accessToken(from identityService: any IdentityService) async throws -> String {
        do {
            return try await identityService.accessToken()
        } catch AuthError.api(_, _, let data, let response) {
            throw FunctionsError.httpError(code: response.statusCode, data: data)
        }
    }
}
