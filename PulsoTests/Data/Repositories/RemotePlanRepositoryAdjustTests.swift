import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct RemotePlanRepositoryAdjustTests {
    private let atual = Plano.exemplo

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PlanRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func makeRepository(
        adjust: MockAdjustPlanRemoteDataSource, container: ModelContainer
    ) -> RemotePlanRepository {
        RemotePlanRepository(
            remote: MockGeneratePlanRemoteDataSource(), adjustRemote: adjust, substituteRemote: MockSubstituteExerciseRemoteDataSource(),
            modelContainer: container
        )
    }

    /// Resposta do servidor: o plano de exemplo na versão 2, com a carga do supino em 42,5 kg.
    private func response(fallbackUsed: Bool = false, status: String = "active") -> GeneratePlanResponseDTO {
        var dto = TrainingPlanDTO(plano: atual)
        dto.version = 2
        dto.status = status
        dto.days[0].exercises[0].loadKg = 42.5
        return GeneratePlanResponseDTO(
            plan: dto,
            meta: GeneratePlanMetaDTO(fallbackUsed: fallbackUsed, retries: 0, latencyMs: 100)
        )
    }

    private func resumo() -> ResumoSemana {
        ResumoSemana(plano: atual, sessoes: [])
    }

    @Test func ajusteSoSubstituiOPlanoNoCacheDepoisDeAceito() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(response())
        let container = try makeContainer()
        container.mainContext.insert(PlanRecord(from: atual))
        let repository = makeRepository(adjust: adjust, container: container)

        let resultado = try await repository.adjust(atual, resumo: resumo(), feedback: "leve")

        #expect(resultado.ajustado)
        #expect(resultado.plano.versao == 2)
        #expect(resultado.plano.treinos[0].exercicios[0].cargaAlvoKg == 42.5)
        #expect(try await repository.load() == atual)

        try await repository.aplicarAjuste(resultado.plano)
        #expect(try await repository.load() == resultado.plano)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<PlanRecord>()) == 1)
    }

    @Test func enviaPlanoResumoEFeedbackNoRequest() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(response())
        let repository = makeRepository(adjust: adjust, container: try makeContainer())

        _ = try await repository.adjust(atual, resumo: resumo(), feedback: "Senti dor no ombro")

        #expect(adjust.callCount == 1)
        #expect(adjust.lastRequest?.feedback == "Senti dor no ombro")
        #expect(adjust.lastRequest?.plan.version == atual.versao)
        #expect(adjust.lastRequest?.summary.sessionsPlanned == 3)
    }

    @Test func fallbackDoServidorDevolveOPlanoAtualSemSalvar() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(response(fallbackUsed: true))
        let container = try makeContainer()
        let repository = makeRepository(adjust: adjust, container: container)

        let resultado = try await repository.adjust(atual, resumo: resumo(), feedback: nil)

        #expect(resultado == AjustePlanoResultado(plano: atual, ajustado: false))
        #expect(try await repository.load() == nil)
    }

    @Test func exercicioQueContinuaMantemOIdAntigo() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(response())
        let repository = makeRepository(adjust: adjust, container: try makeContainer())

        let resultado = try await repository.adjust(atual, resumo: resumo(), feedback: nil)

        #expect(resultado.plano.treinos[0].exercicios[0].id == "1")
        #expect(resultado.plano.treinos[2].exercicios[0].id == "4")
    }

    @Test func respostaComEnumInvalidoLancaRespostaInvalidaENaoSalva() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(response(status: "status_desconhecido"))
        let repository = makeRepository(adjust: adjust, container: try makeContainer())

        await #expect(throws: AjusteErro.respostaInvalida) {
            try await repository.adjust(atual, resumo: resumo(), feedback: nil)
        }
        #expect(try await repository.load() == nil)
    }

    @Test func erroDoTransportePropagaSemSalvar() async throws {
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .failure(AjusteErro.premiumNecessario)
        let repository = makeRepository(adjust: adjust, container: try makeContainer())

        await #expect(throws: AjusteErro.premiumNecessario) {
            try await repository.adjust(atual, resumo: resumo(), feedback: nil)
        }
        #expect(try await repository.load() == nil)
    }

    @Test func pausaPorDorVaiEVoltaDoServidorEFicaGravada() async throws {
        var resposta = response()
        resposta.plan.days[0].exercises[0].paused = true
        resposta.meta.painReported = true
        let adjust = MockAdjustPlanRemoteDataSource()
        adjust.result = .success(resposta)
        let container = try makeContainer()
        container.mainContext.insert(PlanRecord(from: atual))
        let repository = makeRepository(adjust: adjust, container: container)

        let resultado = try await repository.adjust(atual, resumo: resumo(), feedback: "dor no ombro")
        #expect(resultado.dor)
        try await repository.aplicarAjuste(resultado.plano)
        let gravado = try #require(try await repository.load())
        #expect(gravado.pausados.map(\.id) == ["1"])

        _ = try await repository.adjust(gravado, resumo: resumo(), feedback: nil)
        #expect(adjust.lastRequest?.plan.days[0].exercises[0].paused == true)
    }
}
