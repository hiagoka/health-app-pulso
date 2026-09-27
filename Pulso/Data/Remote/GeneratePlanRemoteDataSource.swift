/// Fronteira com a Edge Function `generate-plan`. `RemotePlanRepository`
/// depende só deste protocolo, nunca do `FunctionsClient` diretamente.
protocol GeneratePlanRemoteDataSource: Sendable {
    func generatePlan(_ onboarding: OnboardingData) async throws -> GeneratePlanResponseDTO
}
