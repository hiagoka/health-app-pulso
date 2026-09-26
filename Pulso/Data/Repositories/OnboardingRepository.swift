@MainActor
protocol OnboardingRepository {
    /// Respostas salvas, ou `nil` se o onboarding ainda não foi concluído.
    func load() async throws -> OnboardingData?
    func save(_ data: OnboardingData) async throws
}
