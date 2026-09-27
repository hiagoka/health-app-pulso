@MainActor
protocol PlanRepository {
    /// Plano em cache local, ou `nil` se nenhum foi gerado ainda.
    func load() async throws -> Plano?
    /// Chama a Edge Function, salva o resultado no cache local e o devolve.
    func generate(from onboarding: OnboardingData) async throws -> Plano
}
