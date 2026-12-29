import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct RemotePlanRepositorySubstituteTests {
    private func makeContainer(comPlano: Bool = true) throws -> ModelContainer {
        let container = try ModelContainer(
            for: PlanRecord.self, WorkoutSessionRecord.self, OnboardingRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        if comPlano { container.mainContext.insert(PlanRecord(from: .exemplo)) }
        return container
    }

    private func makeRepository(
        _ remote: MockSubstituteExerciseRemoteDataSource, container: ModelContainer
    ) -> RemotePlanRepository {
        RemotePlanRepository(
            remote: MockGeneratePlanRemoteDataSource(),
            adjustRemote: MockAdjustPlanRemoteDataSource(),
            substituteRemote: remote,
            modelContainer: container
        )
    }

    private func response(nome: String = "Supino inclinado") -> SubstituteExerciseResponseDTO {
        SubstituteExerciseResponseDTO(
            exercise: ExerciseDTO(
                id: nil, order: 2, name: nome, sets: 3, reps: "10-12", loadKg: 14, restSeconds: 75, notes: nil
            ),
            meta: SubstituteExerciseMetaDTO(retries: 0, latencyMs: 100)
        )
    }

    @Test func trocaGravaOExercicioNovoNoPlanoEmCache() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .success(response())
        let repository = makeRepository(remote, container: try makeContainer())

        let resultado = try await repository.substituir(exercicioId: "1", equipamento: [.halteres], motivo: "dor")

        #expect(resultado.exercicio.nome == "Supino inclinado")
        #expect(resultado.exercicio.id != "1")
        #expect(resultado.exercicio.ordem == 1) // a posição do original, não a da resposta
        #expect(resultado.plano.treinos[0].exercicios.map(\.nome) == ["Supino inclinado", "Tríceps corda"])
        #expect(try await repository.load() == resultado.plano)
    }

    @Test func enviaOContextoDoDiaOEquipamentoEOMotivo() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .success(response())
        let repository = makeRepository(remote, container: try makeContainer())

        _ = try await repository.substituir(exercicioId: "1", equipamento: [.halteres, .kettlebell], motivo: "dor")

        #expect(remote.callCount == 1)
        #expect(remote.lastRequest?.exercise.name == "Supino reto")
        #expect(remote.lastRequest?.otherExercises == ["Tríceps corda"])
        #expect(remote.lastRequest?.equipment == ["halteres", "kettlebell"])
        #expect(remote.lastRequest?.reason == "dor")
    }

    @Test func idInexistenteLancaSemChamarOServidor() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.exercicioNaoEncontrado) {
            try await repository.substituir(exercicioId: "nao-existe", equipamento: [.halteres], motivo: nil)
        }
        #expect(remote.callCount == 0)
    }

    @Test func semPlanoEmCacheLancaExercicioNaoEncontrado() async throws {
        let repository = makeRepository(MockSubstituteExerciseRemoteDataSource(), container: try makeContainer(comPlano: false))
        await #expect(throws: TrocaExercicioErro.exercicioNaoEncontrado) {
            try await repository.substituir(exercicioId: "1", equipamento: [.halteres], motivo: nil)
        }
    }

    @Test func semEquipamentoLancaSemChamarOServidor() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.semEquipamento) {
            try await repository.substituir(exercicioId: "1", equipamento: [], motivo: nil)
        }
        #expect(remote.callCount == 0)
    }

    @Test func erroDoServidorPropagaSemAlterarOPlano() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .failure(TrocaExercicioErro.premiumNecessario)
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.premiumNecessario) {
            try await repository.substituir(exercicioId: "1", equipamento: [.halteres], motivo: nil)
        }
        #expect(try await repository.load() == .exemplo)
    }

    @Test func aDorDoPerfilVaiNoPedido() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .success(response())
        let container = try makeContainer()
        container.mainContext.insert(OnboardingRecord(from: OnboardingData(
            objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.halteres], dor: "Dor no ombro"
        )))
        _ = try await makeRepository(remote, container: container)
            .substituir(exercicioId: "1", equipamento: [.halteres], motivo: nil)
        #expect(remote.lastRequest?.dor == "Dor no ombro")
    }
}
