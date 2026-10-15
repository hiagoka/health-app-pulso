/// Double de teste do transporte, usado para exercitar `RemotePlanRepository`
/// sem rede.
final class MockSubstituteExerciseRemoteDataSource: SubstituteExerciseRemoteDataSource, @unchecked Sendable {
    var result: Result<SubstituteExerciseResponseDTO, any Error> = .failure(TrocaExercicioErro.desconhecido)
    private(set) var callCount = 0
    private(set) var lastRequest: SubstituteExerciseRequestDTO?

    func substituteExercise(_ request: SubstituteExerciseRequestDTO) async throws -> SubstituteExerciseResponseDTO {
        callCount += 1
        lastRequest = request
        return try result.get()
    }
}
