/// Fronteira com a Edge Function `adjust-plan`. `RemotePlanRepository`
/// depende só deste protocolo, nunca do `FunctionsClient` diretamente.
protocol AdjustPlanRemoteDataSource: Sendable {
    func adjustPlan(_ request: AdjustPlanRequestDTO) async throws -> GeneratePlanResponseDTO
}
