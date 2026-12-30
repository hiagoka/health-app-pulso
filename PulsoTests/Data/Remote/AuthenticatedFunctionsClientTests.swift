import Auth
import Foundation
import Functions
import Testing
@testable import Pulso

struct AuthenticatedFunctionsClientTests {
    private actor Captura {
        private(set) var request: URLRequest?
        func guardar(_ request: URLRequest) { self.request = request }
    }

    private let url = URL(string: "https://exemplo.invalid/functions/v1")

    private let onboarding = OnboardingData(
        objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres]
    )

    private func client(_ identidade: MockIdentityService, captura: Captura) throws -> FunctionsClient {
        let url = try #require(url)
        return .authenticated(url: url, anonKey: "chave-publica", identityService: identidade) { request in
            await captura.guardar(request)
            let resposta = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            return (Data("{}".utf8), try #require(resposta))
        }
    }

    @Test func mandaOTokenDaPessoaENaoOHeaderAntigo() async throws {
        let captura = Captura()
        let sut = SupabaseWorkoutSyncRemoteDataSource(
            client: try client(MockIdentityService(token: "abc"), captura: captura)
        )
        try await sut.sync(.exemploConcluida)

        let request = try #require(await captura.request)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer abc")
        #expect(request.value(forHTTPHeaderField: "apikey") == "chave-publica")
        #expect(request.value(forHTTPHeaderField: "x-pulso-user-id") == nil)
    }

    @Test func semInternetNoLoginNaoChamaAFuncaoEViraSemConexao() async throws {
        let captura = Captura()
        let sut = SupabaseGeneratePlanRemoteDataSource(
            client: try client(MockIdentityService(failWith: URLError(.notConnectedToInternet)), captura: captura)
        )

        await #expect(throws: PlanoErro.semConexao) {
            try await sut.generatePlan(GeneratePlanRequestDTO(onboarding: onboarding, cargas: []))
        }
        #expect(await captura.request == nil)
    }

    @Test func loginRecusadoViraErroDoServidor() async throws {
        let url = try #require(url)
        let resposta = try #require(
            HTTPURLResponse(url: url, statusCode: 429, httpVersion: nil, headerFields: nil)
        )
        let limite = AuthError.api(
            message: "limite", errorCode: .overRequestRateLimit, underlyingData: Data(), underlyingResponse: resposta
        )
        let sut = SupabaseGeneratePlanRemoteDataSource(
            client: try client(MockIdentityService(failWith: limite), captura: Captura())
        )

        await #expect(throws: PlanoErro.servidor(status: 429)) {
            try await sut.generatePlan(GeneratePlanRequestDTO(onboarding: onboarding, cargas: []))
        }
    }
}
