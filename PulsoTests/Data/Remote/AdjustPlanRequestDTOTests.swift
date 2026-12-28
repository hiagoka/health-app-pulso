import Foundation
import Testing
@testable import Pulso

struct AdjustPlanRequestDTOTests {
    private func json(_ dto: AdjustPlanRequestDTO) throws -> [String: Any] {
        let data = try JSONEncoder().encode(dto)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func planoVaiComEnumsEmSnakeCaseEDataComZ() throws {
        let plano = Plano.exemplo
        let dto = AdjustPlanRequestDTO(plano: plano, resumo: ResumoSemana(plano: plano, sessoes: []), feedback: nil)
        let plan = try #require(try json(dto)["plan"] as? [String: Any])

        #expect(plan["goal"] as? String == "ganho_massa")
        #expect(plan["level"] as? String == "intermediario")
        #expect(plan["status"] as? String == "active")
        #expect((plan["generatedAt"] as? String)?.hasSuffix("Z") == true)
        #expect(plan["daysPerWeek"] as? Int == 3)
    }

    @Test func exercicioNaoLevaIdELevaOsCamposDoContrato() throws {
        let plano = Plano.exemplo
        let dto = AdjustPlanRequestDTO(plano: plano, resumo: ResumoSemana(plano: plano, sessoes: []), feedback: nil)
        let plan = try #require(try json(dto)["plan"] as? [String: Any])
        let days = try #require(plan["days"] as? [[String: Any]])
        let exercicio = try #require((days[0]["exercises"] as? [[String: Any]])?.first)

        #expect(exercicio["id"] == nil)
        #expect(exercicio["name"] as? String == "Supino reto")
        #expect(exercicio["sets"] as? Int == 4)
        #expect(exercicio["reps"] as? String == "8-10")
        #expect(exercicio["loadKg"] as? Double == 40)
        #expect(exercicio["restSeconds"] as? Double == 90)
    }

    @Test func mediasSemDadosVaoComoNullEnaoOmitidas() throws {
        let plano = Plano.exemplo
        let sessao = SessaoTreino(
            id: "s", diaIndex: 1, iniciadaEm: plano.geradoEm.addingTimeInterval(10),
            concluidaEm: plano.geradoEm.addingTimeInterval(600),
            // De um exercício que não está no plano: o dia conta, as médias ficam vazias.
            registros: [RegistroSerie(
                id: "r", exercicioId: "outro", numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: plano.geradoEm
            )]
        )
        let dto = AdjustPlanRequestDTO(plano: plano, resumo: ResumoSemana(plano: plano, sessoes: [sessao]), feedback: "ok")
        let summary = try #require(try json(dto)["summary"] as? [String: Any])
        let dias = try #require(summary["days"] as? [[String: Any]])
        let exercicio = try #require((dias[0]["exercises"] as? [[String: Any]])?.first)

        #expect(summary["sessionsCompleted"] as? Int == 1)
        #expect(summary["sessionsPlanned"] as? Int == 3)
        #expect(dias[0]["completed"] as? Bool == true)
        for chave in ["avgLoadKg", "avgReps", "avgRpe"] {
            #expect(exercicio.keys.contains(chave))
            #expect(exercicio[chave] is NSNull)
        }
        #expect(exercicio["plannedSets"] as? Int == 4)
        #expect(exercicio["completedSets"] as? Int == 0)
    }
}
