import SwiftData

@MainActor
final class RemotePlanRepository: PlanRepository {
    private let remote: any GeneratePlanRemoteDataSource
    private let adjustRemote: any AdjustPlanRemoteDataSource
    /// Guardar o container, não só o context: um `ModelContext` não mantém o
    /// `ModelContainer` vivo sozinho (mesma lição do Bloco de Onboarding).
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init(
        remote: any GeneratePlanRemoteDataSource,
        adjustRemote: any AdjustPlanRemoteDataSource,
        modelContainer: ModelContainer
    ) {
        self.remote = remote
        self.adjustRemote = adjustRemote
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

    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado {
        let request = AdjustPlanRequestDTO(plano: plano, resumo: resumo, feedback: feedback)
        let response = try await adjustRemote.adjustPlan(request)
        guard !response.meta.fallbackUsed else {
            return AjustePlanoResultado(plano: plano, aplicado: false)
        }
        guard let ajustado = try? response.plan.toDomain() else { throw AjusteErro.respostaInvalida }
        let comIdsPreservados = ajustado.reaproveitandoIds(de: plano)
        try save(comIdsPreservados)
        return AjustePlanoResultado(plano: comIdsPreservados, aplicado: true)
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
