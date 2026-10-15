/// Fronteira com a Edge Function `substitute-exercise`. `RemotePlanRepository`
/// depende só deste protocolo, nunca do `FunctionsClient` diretamente.
protocol SubstituteExerciseRemoteDataSource: Sendable {
    func substituteExercise(_ request: SubstituteExerciseRequestDTO) async throws -> SubstituteExerciseResponseDTO
}
