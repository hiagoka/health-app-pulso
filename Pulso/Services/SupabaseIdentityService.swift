import Auth
import Foundation

/// Login anônimo do Supabase Auth. A sessão fica no Keychain, que sobrevive à
/// reinstalação do app: sem isso, reinstalar bastaria pra ganhar outra geração
/// grátis.
actor SupabaseIdentityService: IdentityService {
    private let client: AuthClient
    /// Avisa quem precisa usar o mesmo id (hoje, a RevenueCat).
    private let onIdentified: @Sendable (String) async -> Void
    /// Chamadas simultâneas esperam a mesma resposta. Sem isso, a primeira
    /// abertura do app poderia criar duas identidades.
    private var inFlight: Task<Session, any Error>?

    init(client: AuthClient, onIdentified: @escaping @Sendable (String) async -> Void = { _ in }) {
        self.client = client
        self.onIdentified = onIdentified
    }

    /// O `sub` do JWT é minúsculo e o `uuidString` do Swift é maiúsculo; o
    /// servidor compara os dois como texto.
    static func userID(of user: User) -> String {
        user.id.uuidString.lowercased()
    }

    func accessToken() async throws -> String {
        if let inFlight {
            return try await inFlight.value.accessToken
        }
        let task = Task { [client] in try await Self.session(client) }
        inFlight = task
        defer { inFlight = nil }

        let session = try await task.value
        let userID = Self.userID(of: session.user)
        Task { [onIdentified] in await onIdentified(userID) }
        return session.accessToken
    }

    /// Só cria identidade nova quando não existe nenhuma: primeira abertura, ou
    /// sessão que o servidor recusou de vez (o SDK a apaga nesse caso). Falha
    /// de rede sobe como erro, porque trocar de identidade perderia o histórico.
    private static func session(_ client: AuthClient) async throws -> Session {
        do {
            return try await client.session
        } catch AuthError.sessionMissing {
            return try await client.signInAnonymously()
        }
    }
}
