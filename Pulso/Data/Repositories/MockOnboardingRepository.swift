/// Implementação em memória, para Previews e testes.
@MainActor
final class MockOnboardingRepository: OnboardingRepository {
    private(set) var stored: OnboardingData?
    private(set) var saveCount = 0
    var saveError: (any Error)?

    init(stored: OnboardingData? = nil) {
        self.stored = stored
    }

    func load() async throws -> OnboardingData? {
        stored
    }

    func save(_ data: OnboardingData) async throws {
        if let saveError { throw saveError }
        stored = data
        saveCount += 1
    }
}
