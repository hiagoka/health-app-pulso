import SwiftData

@MainActor
final class SwiftDataOnboardingRepository: OnboardingRepository {
    /// O `ModelContext` não mantém o container vivo. Guardar a referência
    /// aqui evita usar o contexto depois de o container ser liberado.
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func load() async throws -> OnboardingData? {
        guard let record = try context.fetch(FetchDescriptor<OnboardingRecord>()).first else {
            return nil
        }
        guard let data = record.toDomain() else {
            throw OnboardingRepositoryError.corruptedRecord
        }
        return data
    }

    func save(_ data: OnboardingData) async throws {
        if let record = try context.fetch(FetchDescriptor<OnboardingRecord>()).first {
            record.update(from: data)
        } else {
            context.insert(OnboardingRecord(from: data))
        }
        try context.save()
    }
}
