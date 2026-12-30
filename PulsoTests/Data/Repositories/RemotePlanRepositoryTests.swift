import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct RemotePlanRepositoryTests {
    private struct FalhaGenerica: Error {}

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PlanRecord.self, WorkoutSessionRecord.self, OnboardingRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func makeResponse(fallbackUsed: Bool = false, savedPlanReturned: Bool? = nil) -> GeneratePlanResponseDTO {
        GeneratePlanResponseDTO(
            plan: TrainingPlanDTO(
                version: 1, status: "active", generatedAt: "2026-09-27T10:00:00.000Z",
                goal: "forca", level: "avancado", daysPerWeek: 1,
                days: [PlanDayDTO(dayIndex: 1, focus: "Full body", exercises: [
                    ExerciseDTO(id: nil, order: 1, name: "Agachamento", sets: 3, reps: "8", loadKg: 50, restSeconds: nil, notes: nil),
                ])]
            ),
            meta: GeneratePlanMetaDTO(fallbackUsed: fallbackUsed, savedPlanReturned: savedPlanReturned, retries: 0, latencyMs: 100)
        )
    }

    @Test func loadSemPlanoCacheadoDevolveNil() async throws {
        let repository = RemotePlanRepository(
            remote: MockGeneratePlanRemoteDataSource(),
            adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(),
            modelContainer: try makeContainer()
        )
        #expect(try await repository.load() == nil)
    }

    @Test func generateMapeiaSalvaEDevolveOPlano() async throws {
        let remote = MockGeneratePlanRemoteDataSource()
        remote.result = .success(makeResponse())
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
        )

        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])
        let resultado = try await repository.generate(from: onboarding)
        let plano = resultado.plano

        #expect(!resultado.reserva)

        #expect(plano.treinos.first?.exercicios.first?.nome == "Agachamento")
        #expect(remote.callCount == 1)
        #expect(try await repository.load() == plano)
    }

    @Test func proporNovoNaoSalvaERecusaPlanoQueNaoSegueAsRespostas() async throws {
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])
        let remote = MockGeneratePlanRemoteDataSource()
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
        )
        try await repository.aplicarAjuste(.exemplo)

        remote.result = .success(makeResponse())
        let novo = try await repository.proporNovo(para: onboarding, noLugarDe: .exemplo)
        #expect(novo.treinos.first?.exercicios.first?.nome == "Agachamento")
        #expect(novo.comecouEm != nil)
        for resposta in [makeResponse(fallbackUsed: true), makeResponse(savedPlanReturned: true)] {
            remote.result = .success(resposta)
            await #expect(throws: PlanoErro.self) {
                try await repository.proporNovo(para: onboarding, noLugarDe: .exemplo)
            }
        }
        #expect(try await repository.load() == .exemplo)

        try await repository.aplicarAjuste(novo)
        #expect(try await repository.load() == novo)
    }

    @Test func planoNovoPedeComOsPesosUsadosENaoHerdaOsQueNinguemUsou() async throws {
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])
        let container = try makeContainer()
        let remote = MockGeneratePlanRemoteDataSource()
        remote.result = .success(makeResponse())
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: container
        )
        var atual = Plano.exemplo
        atual.treinos[0].exercicios[0].nome = "Agachamento"
        atual.treinos[0].exercicios[0].cargaAlvoKg = 80
        // Só no plano: a carga que chegou, 50, é a que vale.
        #expect(try await repository.proporNovo(para: onboarding, noLugarDe: atual).treinos[0].exercicios[0].cargaAlvoKg == 50)
        #expect(remote.lastRequest?.historico.isEmpty == true)

        let serie = RegistroSerie(
            id: "r", exercicioId: atual.treinos[0].exercicios[0].id, numero: 1, cargaKg: 20, repeticoes: 12, rpe: nil, completedAt: .now
        )
        container.mainContext.insert(WorkoutSessionRecord(
            from: SessaoTreino(id: "s", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil, registros: [serie])
        ))
        #expect(try await repository.proporNovo(para: onboarding, noLugarDe: atual).treinos[0].exercicios[0].cargaAlvoKg == 22.5)
        #expect(remote.lastRequest?.historico.map(\.cargaKg) == [20])
    }

    @Test func planoAnteriorEIdentificadoESalvo() async throws {
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])
        // `nil`: servidor que ainda não manda o campo.
        for (campo, esperado) in [(true, true), (false, false), (nil, false)] as [(Bool?, Bool)] {
            let remote = MockGeneratePlanRemoteDataSource()
            remote.result = .success(makeResponse(savedPlanReturned: campo))
            let repository = RemotePlanRepository(
                remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
            )
            let resultado = try await repository.generate(from: onboarding)
            #expect(resultado.anterior == esperado)
            #expect(try await repository.load() == resultado.plano)
        }
    }

    @Test func planoReservaSoESalvoQuandoOUsuarioAceita() async throws {
        let remote = MockGeneratePlanRemoteDataSource()
        remote.result = .success(makeResponse(fallbackUsed: true))
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
        )
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])

        let resultado = try await repository.generate(from: onboarding)
        #expect(resultado.reserva)
        #expect(try await repository.load() == nil)

        try await repository.usarReserva(resultado.plano)
        #expect(try await repository.load() == resultado.plano)
    }

    @Test func generateDeNovoSubstituiOCacheEmVezDeDuplicar() async throws {
        let remote = MockGeneratePlanRemoteDataSource()
        remote.result = .success(makeResponse())
        let container = try makeContainer()
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: container
        )
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])

        _ = try await repository.generate(from: onboarding)
        _ = try await repository.generate(from: onboarding)

        #expect(try container.mainContext.fetchCount(FetchDescriptor<PlanRecord>()) == 1)
    }

    @Test func erroDoTransportePropagaSemSalvarNada() async throws {
        let remote = MockGeneratePlanRemoteDataSource()
        remote.result = .failure(PlanoErro.semConexao)
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
        )
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])

        await #expect(throws: PlanoErro.semConexao) {
            try await repository.generate(from: onboarding)
        }
        #expect(try await repository.load() == nil)
    }

    @Test func respostaComEnumInvalidoLancaRespostaInvalidaENaoSalva() async throws {
        let remote = MockGeneratePlanRemoteDataSource()
        var response = makeResponse()
        response = GeneratePlanResponseDTO(
            plan: TrainingPlanDTO(
                version: 1, status: "status_desconhecido", generatedAt: response.plan.generatedAt,
                goal: response.plan.goal, level: response.plan.level, daysPerWeek: response.plan.daysPerWeek,
                days: response.plan.days
            ),
            meta: response.meta
        )
        remote.result = .success(response)
        let repository = RemotePlanRepository(
            remote: remote, adjustRemote: MockAdjustPlanRemoteDataSource(), substituteRemote: MockSubstituteExerciseRemoteDataSource(), modelContainer: try makeContainer()
        )
        let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 1, equipamento: [.nenhum])

        await #expect(throws: PlanoErro.respostaInvalida) {
            try await repository.generate(from: onboarding)
        }
        #expect(try await repository.load() == nil)
    }
}
