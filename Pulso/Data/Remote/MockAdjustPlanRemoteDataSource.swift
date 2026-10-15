/// Double de teste do transporte, usado para exercitar `RemotePlanRepository`
/// sem rede.
final class MockAdjustPlanRemoteDataSource: AdjustPlanRemoteDataSource, @unchecked Sendable {
    var result: Result<GeneratePlanResponseDTO, any Error> = .failure(AjusteErro.desconhecido)
    private(set) var callCount = 0
    private(set) var lastRequest: AdjustPlanRequestDTO?

    func adjustPlan(_ request: AdjustPlanRequestDTO) async throws -> GeneratePlanResponseDTO {
        callCount += 1
        lastRequest = request
        return try result.get()
    }
}
