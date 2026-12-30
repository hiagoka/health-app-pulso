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
            options: [nome, "Elevação pélvica"].map { nome in
                SwapOptionDTO(exercise: ExerciseDTO(
                    id: nil, order: 2, name: nome, sets: 3, reps: "10-12", loadKg: 14, restSeconds: 75, notes: nil
                ), otherMuscle: nome == "Elevação pélvica" ? "gluteos" : nil)
            },
            meta: SubstituteExerciseMetaDTO(retries: 0, latencyMs: 100)
        )
    }

    @Test func soAEscolhidaVaiParaOPlanoEmCache() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .success(response())
        let repository = makeRepository(remote, container: try makeContainer())

        let opcoes = try await repository.alternativas(
            exercicioId: "1", equipamento: [.halteres], motivo: "dor", jaVistas: []
        )
        #expect(opcoes.map(\.outroMusculo) == [nil, .gluteos])
        #expect(try await repository.load() == .exemplo) // só muda quando o usuário escolhe

        let resultado = try await repository.substituir(exercicioId: "1", por: opcoes[0].exercicio)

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

        _ = try await repository.alternativas(exercicioId: "1", equipamento: [.halteres, .kettlebell], motivo: "dor", jaVistas: ["Crucifixo"])

        #expect(remote.callCount == 1)
        #expect(remote.lastRequest?.exercise.name == "Supino reto")
        #expect(remote.lastRequest?.otherExercises == ["Tríceps corda"])
        #expect(remote.lastRequest?.equipment == ["halteres", "kettlebell"])
        #expect(remote.lastRequest?.reason == "dor")
        #expect(remote.lastRequest?.seen == ["Crucifixo"])
    }

    @Test func idInexistenteLancaSemChamarOServidor() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.exercicioNaoEncontrado) {
            try await repository.alternativas(exercicioId: "nao-existe", equipamento: [.halteres], motivo: nil, jaVistas: [])
        }
        #expect(remote.callCount == 0)
    }

    @Test func semPlanoEmCacheLancaExercicioNaoEncontrado() async throws {
        let repository = makeRepository(MockSubstituteExerciseRemoteDataSource(), container: try makeContainer(comPlano: false))
        await #expect(throws: TrocaExercicioErro.exercicioNaoEncontrado) {
            try await repository.alternativas(exercicioId: "1", equipamento: [.halteres], motivo: nil, jaVistas: [])
        }
    }

    @Test func semEquipamentoLancaSemChamarOServidor() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.semEquipamento) {
            try await repository.alternativas(exercicioId: "1", equipamento: [], motivo: nil, jaVistas: [])
        }
        #expect(remote.callCount == 0)
    }

    @Test func erroDoServidorPropagaSemAlterarOPlano() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .failure(TrocaExercicioErro.premiumNecessario)
        let repository = makeRepository(remote, container: try makeContainer())

        await #expect(throws: TrocaExercicioErro.premiumNecessario) {
            try await repository.alternativas(exercicioId: "1", equipamento: [.halteres], motivo: nil, jaVistas: [])
        }
        #expect(try await repository.load() == .exemplo)
    }

    @Test func aDorEOsPesosVaoNoPedido() async throws {
        let remote = MockSubstituteExerciseRemoteDataSource()
        remote.result = .success(response())
        let container = try makeContainer()
        container.mainContext.insert(OnboardingRecord(from: OnboardingData(
            objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.halteres], pesoKg: 80, dor: "Dor no ombro"
        )))
        container.mainContext.insert(WorkoutSessionRecord(from: SessaoTreino(
            id: "s", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil, registros: [RegistroSerie(
                id: "r", exercicioId: "1", numero: 1, cargaKg: 20, repeticoes: 12, rpe: nil, completedAt: .now
            )]
        )))
        _ = try await makeRepository(remote, container: container)
            .alternativas(exercicioId: "1", equipamento: [.halteres], motivo: nil, jaVistas: [])
        #expect(remote.lastRequest?.dor == "Dor no ombro")
        #expect(remote.lastRequest?.pesoKg == 80)
        #expect(remote.lastRequest?.historico.map(\.nome) == ["Supino reto"])
        #expect(remote.lastRequest?.historico.map(\.cargaKg) == [20])
    }
}
