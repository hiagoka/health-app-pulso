/// Double de teste do transporte, usado para exercitar `RemotePlanRepository`
/// sem rede (mapeamento DTO -> Domain, cache, propagação de erro).
final class MockGeneratePlanRemoteDataSource: GeneratePlanRemoteDataSource, @unchecked Sendable {
    var result: Result<GeneratePlanResponseDTO, any Error> = .failure(PlanoErro.desconhecido)
    private(set) var callCount = 0
    private(set) var lastRequest: GeneratePlanRequestDTO?

    func generatePlan(_ pedido: GeneratePlanRequestDTO) async throws -> GeneratePlanResponseDTO {
        callCount += 1
        lastRequest = pedido
        return try result.get()
    }
}
