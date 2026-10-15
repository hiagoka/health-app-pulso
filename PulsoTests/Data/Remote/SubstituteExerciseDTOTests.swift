import Foundation
import Testing
@testable import Pulso

struct SubstituteExerciseDTOTests {
    private func json(motivo: String?) throws -> [String: Any] {
        let plano = Plano.exemplo
        let treino = plano.treinos[0]
        let dto = SubstituteExerciseRequestDTO(
            plano: plano, treino: treino, exercicio: treino.exercicios[0],
            equipamento: [.halteres, .barraAnilhas], motivo: motivo
        )
        let data = try JSONEncoder().encode(dto)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func levaOContextoDoDiaEOPerfil() throws {
        let corpo = try json(motivo: "Dor no ombro")
        #expect(corpo["dayFocus"] as? String == "Peito e tríceps")
        #expect(corpo["otherExercises"] as? [String] == ["Tríceps corda"])
        #expect(corpo["goal"] as? String == "ganho_massa")
        #expect(corpo["level"] as? String == "intermediario")
        #expect(corpo["reason"] as? String == "Dor no ombro")
    }

    @Test func equipamentoVaiComOsRawValuesDoBackend() throws {
        #expect(try json(motivo: nil)["equipment"] as? [String] == ["halteres", "barra_anilhas"])
    }

    @Test func exercicioVaiSemIdEComOsCamposDoContrato() throws {
        let exercicio = try #require(try json(motivo: nil)["exercise"] as? [String: Any])
        #expect(exercicio["id"] == nil)
        #expect(exercicio["order"] as? Int == 1)
        #expect(exercicio["name"] as? String == "Supino reto")
        #expect(exercicio["sets"] as? Int == 4)
        #expect(exercicio["reps"] as? String == "8-10")
        #expect(exercicio["loadKg"] as? Double == 40)
    }

    @Test func semMotivoAChaveReasonFicaAusente() throws {
        #expect(try json(motivo: nil)["reason"] == nil)
    }
}
