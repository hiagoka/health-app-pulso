/// Identidade da pessoa no servidor, criada sozinha, sem tela de login.
protocol IdentityService: Sendable {
    /// Token válido para chamar o servidor. Cria a identidade na primeira vez
    /// e renova o token quando ele vence.
    func accessToken() async throws -> String
}
