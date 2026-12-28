/// Token fixo, para Previews e testes. Com `failWith`, falha sempre.
struct MockIdentityService: IdentityService {
    var token = "token-de-teste"
    var failWith: (any Error)?

    func accessToken() async throws -> String {
        if let failWith { throw failWith }
        return token
    }
}
