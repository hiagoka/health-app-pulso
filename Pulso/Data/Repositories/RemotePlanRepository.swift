import SwiftData

@MainActor
final class RemotePlanRepository: PlanRepository {
    private let remote: any GeneratePlanRemoteDataSource
    private let adjustRemote: any AdjustPlanRemoteDataSource
    private let substituteRemote: any SubstituteExerciseRemoteDataSource
    /// Guardar o container, não só o context: um `ModelContext` não mantém o
    /// `ModelContainer` vivo sozinho (mesma lição do Bloco de Onboarding).
    private let modelContainer: ModelContainer
    private var context: ModelContext { modelContainer.mainContext }

    init(
        remote: any GeneratePlanRemoteDataSource,
        adjustRemote: any AdjustPlanRemoteDataSource,
        substituteRemote: any SubstituteExerciseRemoteDataSource,
        modelContainer: ModelContainer
    ) {
        self.remote = remote
        self.adjustRemote = adjustRemote
        self.substituteRemote = substituteRemote
        self.modelContainer = modelContainer
    }

    func load() async throws -> Plano? {
        try context.fetch(FetchDescriptor<PlanRecord>()).first?.toDomain()
    }

    func generate(from onboarding: OnboardingData) async throws -> GeracaoPlanoResultado {
        let response = try await remote.generatePlan(onboarding)
        let plano = try response.plan.toDomain()
        if !response.meta.fallbackUsed { try save(plano) }
        return GeracaoPlanoResultado(
            plano: plano,
            reserva: response.meta.fallbackUsed,
            anterior: response.meta.savedPlanReturned == true
        )
    }

    func usarReserva(_ plano: Plano) async throws {
        try save(plano)
    }

    func proporNovo(para onboarding: OnboardingData, noLugarDe atual: Plano) async throws -> Plano {
        let response = try await remote.generatePlan(onboarding)
        // O plano reserva e o da geração grátis não seguem as respostas.
        guard !response.meta.fallbackUsed, response.meta.savedPlanReturned != true else {
            throw PlanoErro.servidor(status: nil)
        }
        return try response.plan.toDomain().herdando(de: atual)
    }

    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado {
        let request = AdjustPlanRequestDTO(plano: plano, resumo: resumo, feedback: feedback, dor: try dorDoPerfil())
        let response = try await adjustRemote.adjustPlan(request)
        let dor = response.meta.painReported == true
        guard !response.meta.fallbackUsed else {
            return AjustePlanoResultado(plano: plano, ajustado: false, dor: dor)
        }
        guard var ajustado = try? response.plan.toDomain() else { throw AjusteErro.respostaInvalida }
        // O servidor não conhece as datas.
        ajustado.comecouEm = plano.comecouEm
        ajustado = ajustado.reaproveitandoIds(de: plano).datandoPausas(desde: plano)
        return AjustePlanoResultado(plano: ajustado, ajustado: true, dor: dor)
    }

    func aplicarAjuste(_ plano: Plano) async throws {
        try save(plano)
    }

    func substituir(
        exercicioId: String, equipamento: [Equipamento], motivo: String?
    ) async throws -> TrocaExercicioResultado {
        guard !equipamento.isEmpty else { throw TrocaExercicioErro.semEquipamento }
        guard let plano = try await load(),
              let treino = plano.treinos.first(where: { $0.exercicios.contains { $0.id == exercicioId } }),
              let original = treino.exercicios.first(where: { $0.id == exercicioId })
        else { throw TrocaExercicioErro.exercicioNaoEncontrado }

        let request = SubstituteExerciseRequestDTO(
            plano: plano, treino: treino, exercicio: original, equipamento: equipamento, motivo: motivo,
            dor: try dorDoPerfil()
        )
        let response = try await substituteRemote.substituteExercise(request)
        // `toDomain` gera o id do exercício novo; calcular uma vez só.
        let substituto = response.exercise.toDomain
        guard let atualizado = plano.substituindo(exercicioId: exercicioId, por: substituto),
              let novo = atualizado.treinos.flatMap(\.exercicios).first(where: { $0.id == substituto.id })
        else { throw TrocaExercicioErro.respostaInvalida }
        try save(atualizado)
        return TrocaExercicioResultado(plano: atualizado, exercicio: novo)
    }

    /// Lida aqui, e não pedida a quem chama, para nenhum pedido à IA esquecer dela.
    private func dorDoPerfil() throws -> String? {
        try context.fetch(FetchDescriptor<OnboardingRecord>()).first?.dor
    }

    private func save(_ plano: Plano) throws {
        if let record = try context.fetch(FetchDescriptor<PlanRecord>()).first {
            try guardarNomesNosTreinos(de: record.toDomain())
            record.update(from: plano)
        } else {
            context.insert(PlanRecord(from: plano))
        }
        try context.save()
    }

    /// Os treinos só guardam ids: antes de o plano mudar, eles levam os nomes
    /// que só o plano antigo conhece. Vai no mesmo `save` do plano novo.
    private func guardarNomesNosTreinos(de anterior: Plano) throws {
        for record in try context.fetch(FetchDescriptor<WorkoutSessionRecord>()) {
            let sessao = record.toDomain()
            let completa = sessao.guardandoNomes(de: anterior)
            if completa != sessao { record.update(from: completa) }
        }
    }
}
