import Auth
import Foundation
import Testing
@testable import Pulso

struct SupabaseIdentityServiceTests {
    private static let usuario = "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee"
    private static let outroUsuario = "11111111-2222-4333-8444-555555555555"

    /// Faz o papel do Keychain.
    private final class Armazenamento: AuthLocalStorage, @unchecked Sendable {
        private let lock = NSLock()
        private var dados: [String: Data] = [:]
        func store(key: String, value: Data) { lock.withLock { dados[key] = value } }
        func retrieve(key: String) -> Data? { lock.withLock { dados[key] } }
        func remove(key: String) { lock.withLock { dados[key] = nil } }
    }

    /// Faz o papel do servidor de login.
    private actor Servidor {
        enum Renovacao { case funciona, semInternet, recusada }
        private(set) var cadastros = 0
        private(set) var renovacoes = 0
        private(set) var identificados: [String] = []
        private var validade: TimeInterval
        private let renovacao: Renovacao

        init(validade: TimeInterval = 3600, renovacao: Renovacao = .funciona) {
            self.validade = validade
            self.renovacao = renovacao
        }

        func identificar(_ id: String) { identificados.append(id) }

        func responder(_ request: URLRequest) async throws -> (Data, URLResponse) {
            let url = try #require(request.url)
            if url.lastPathComponent == "signup" {
                cadastros += 1
                // Dá tempo de uma segunda chamada chegar no meio.
                try await Task.sleep(for: .milliseconds(50))
                let id = cadastros == 1 ? usuario : outroUsuario
                defer { validade = 3600 }
                return try resposta(url, 200, sessao(token: "token-\(cadastros)", id: id, validade: validade))
            }
            renovacoes += 1
            switch renovacao {
            case .funciona:
                return try resposta(url, 200, sessao(token: "renovado", id: usuario, validade: 3600))
            case .semInternet:
                throw URLError(.notConnectedToInternet)
            case .recusada:
                return try resposta(url, 400, ["code": "refresh_token_not_found", "message": "Invalid Refresh Token"])
            }
        }

        private func resposta(_ url: URL, _ status: Int, _ corpo: [String: Any]) throws -> (Data, URLResponse) {
            let http = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil,
                headerFields: ["X-Supabase-Api-Version": "2024-01-01"]
            )
            return (try JSONSerialization.data(withJSONObject: corpo), try #require(http))
        }

        private func sessao(token: String, id: String, validade: TimeInterval) -> [String: Any] {
            [
                "access_token": token, "refresh_token": "r-\(token)", "token_type": "bearer",
                "expires_in": validade, "expires_at": Date.now.timeIntervalSince1970 + validade,
                "user": [
                    "id": id, "aud": "authenticated", "role": "authenticated", "is_anonymous": true,
                    "app_metadata": [String: String](), "user_metadata": [String: String](),
                    "created_at": "2026-12-28T10:00:00Z", "updated_at": "2026-12-28T10:00:00Z",
                ] as [String: Any],
            ]
        }
    }

    private func makeSUT(
        _ servidor: Servidor, armazenamento: Armazenamento = Armazenamento(), host: String = "exemplo.invalid"
    ) throws -> SupabaseIdentityService {
        let url = try #require(URL(string: "https://\(host)/auth/v1"))
        let client = AuthClient(
            url: url, storageKey: SupabaseEnvironment.sessionKey(for: url), localStorage: armazenamento,
            fetch: { try await servidor.responder($0) }, autoRefreshToken: false
        )
        return SupabaseIdentityService(client: client) { await servidor.identificar($0) }
    }

    @Test func primeiraChamadaCriaAIdentidadeEAsSeguintesReaproveitam() async throws {
        let servidor = Servidor()
        let sut = try makeSUT(servidor)

        #expect(try await sut.accessToken() == "token-1")
        #expect(try await sut.accessToken() == "token-1")
        #expect(await servidor.cadastros == 1)
    }

    @Test func chamadasSimultaneasCriamUmaIdentidadeSo() async throws {
        let servidor = Servidor()
        let sut = try makeSUT(servidor)

        async let primeira = sut.accessToken()
        async let segunda = sut.accessToken()
        async let terceira = sut.accessToken()

        #expect(try await [primeira, segunda, terceira] == ["token-1", "token-1", "token-1"])
        #expect(await servidor.cadastros == 1)
    }

    @Test func reabrirOAppMantemAIdentidade() async throws {
        let servidor = Servidor()
        let armazenamento = Armazenamento()
        _ = try await makeSUT(servidor, armazenamento: armazenamento).accessToken()

        #expect(try await makeSUT(servidor, armazenamento: armazenamento).accessToken() == "token-1")
        #expect(await servidor.cadastros == 1)
    }

    @Test func cadaServidorTemASuaIdentidade() async throws {
        let armazenamento = Armazenamento()
        let local = Servidor()
        let nuvem = Servidor()
        _ = try await makeSUT(local, armazenamento: armazenamento, host: "local.invalid").accessToken()
        _ = try await makeSUT(nuvem, armazenamento: armazenamento, host: "nuvem.invalid").accessToken()
        #expect(await nuvem.cadastros == 1)

        // Voltar ao primeiro reencontra a identidade de antes.
        _ = try await makeSUT(local, armazenamento: armazenamento, host: "local.invalid").accessToken()
        #expect(await local.cadastros == 1)
    }

    @Test func tokenVencidoERenovadoSemTrocarDeIdentidade() async throws {
        let servidor = Servidor(validade: -10)
        let sut = try makeSUT(servidor)
        _ = try await sut.accessToken()

        #expect(try await sut.accessToken() == "renovado")
        #expect(await servidor.cadastros == 1)
    }

    @Test func semInternetNaRenovacaoNuncaCriaOutraIdentidade() async throws {
        let servidor = Servidor(validade: -10, renovacao: .semInternet)
        let sut = try makeSUT(servidor)
        _ = try await sut.accessToken()

        await #expect(throws: URLError.self) { try await sut.accessToken() }
        await #expect(throws: URLError.self) { try await sut.accessToken() }
        #expect(await servidor.cadastros == 1)
        // O SDK tenta mais de uma vez por chamada antes de desistir.
        #expect(await servidor.renovacoes >= 2)
    }

    @Test func sessaoRecusadaDeVezViraIdentidadeNova() async throws {
        let servidor = Servidor(validade: -10, renovacao: .recusada)
        let sut = try makeSUT(servidor)
        _ = try await sut.accessToken()

        #expect(try await sut.accessToken() == "token-2")
        #expect(await servidor.cadastros == 2)
    }

    @Test func avisaOIdEmMinusculasComoNoToken() async throws {
        let servidor = Servidor()
        _ = try await makeSUT(servidor).accessToken()

        for _ in 0..<50 where await servidor.identificados.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await servidor.identificados == [Self.usuario])
    }
}
