import SwiftData

@MainActor
final class RemotePlanRepository: PlanRepository {
    private let remote: any GeneratePlanRemoteDataSource
    /// Guardar o container, não só o context: um `ModelContext` não mantém o
    /// `ModelContainer` vivo sozinho (mesma lição do Bloco de Onboarding).
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init(remote: any GeneratePlanRemoteDataSource, modelContainer: ModelContainer) {
        self.remote = remote
        self.modelContainer = modelContainer
    }

    func load() async throws -> Plano? {
        try context.fetch(FetchDescriptor<PlanRecord>()).first?.toDomain()
    }

    func generate(from onboarding: OnboardingData) async throws -> Plano {
        let response = try await remote.generatePlan(onboarding)
        let plano = try response.plan.toDomain()
        try save(plano)
        return plano
    }

    private func save(_ plano: Plano) throws {
        if let record = try context.fetch(FetchDescriptor<PlanRecord>()).first {
            record.update(from: plano)
        } else {
            context.insert(PlanRecord(from: plano))
        }
        try context.save()
    }
}
