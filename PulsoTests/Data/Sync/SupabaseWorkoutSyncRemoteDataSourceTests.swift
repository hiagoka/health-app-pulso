import Foundation
import Functions
import Testing
@testable import Pulso

struct SupabaseWorkoutSyncRemoteDataSourceTests {
    private actor Captura {
        private(set) var request: URLRequest?
        func guardar(_ request: URLRequest) { self.request = request }
    }

    private func dataSource(status: Int, captura: Captura) throws -> SupabaseWorkoutSyncRemoteDataSource {
        let url = try #require(URL(string: "https://exemplo.invalid/functions/v1"))
        let client = FunctionsClient(url: url, headers: [:], fetch: { request in
            await captura.guardar(request)
            let resposta = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            return (Data("{}".utf8), try #require(resposta))
        })
        return SupabaseWorkoutSyncRemoteDataSource(client: client, appUserID: "usuario-1")
    }

    @Test func enviaODonoDoTreinoNoHeader() async throws {
        let captura = Captura()
        try await dataSource(status: 200, captura: captura).sync(.exemploConcluida)

        let request = try #require(await captura.request)
        #expect(request.value(forHTTPHeaderField: "x-pulso-user-id") == "usuario-1")
        #expect(request.url?.lastPathComponent == "sync-workout-logs")
    }

    @Test func treinoDeOutroUsuarioViraErroDoServidor() async throws {
        let sut = try dataSource(status: 403, captura: Captura())
        await #expect(throws: WorkoutSyncError.servidor(status: 403)) {
            try await sut.sync(.exemploConcluida)
        }
    }
}
