import Foundation
import Testing
@testable import Pulso

struct TrainingPlanDTOMappingTests {
    private func makeDTO(
        status: String = "active", goal: String = "ganho_massa", level: String = "intermediario",
        generatedAt: String = "2026-09-27T10:00:00.000Z"
    ) -> TrainingPlanDTO {
        TrainingPlanDTO(
            version: 1, status: status, generatedAt: generatedAt, goal: goal, level: level, daysPerWeek: 2,
            days: [
                PlanDayDTO(dayIndex: 2, focus: "Pernas", exercises: [
                    ExerciseDTO(id: nil, order: 1, name: "Agachamento", sets: 4, reps: "6-8", loadKg: 60, restSeconds: 120, notes: nil),
                ]),
                PlanDayDTO(dayIndex: 1, focus: "Peito", exercises: [
                    ExerciseDTO(id: "abc", order: 1, name: "Supino", sets: 3, reps: "8-10", loadKg: 40, restSeconds: nil, notes: "Leve"),
                ]),
            ]
        )
    }

    @Test func mapeiaCamposEscalares() throws {
        let plano = try makeDTO().toDomain()
        #expect(plano.versao == 1)
        #expect(plano.status == .ativo)
        #expect(plano.objetivo == .ganhoMassa)
        #expect(plano.nivel == .intermediario)
        #expect(plano.diasPorSemana == 2)
    }

    @Test func naoOrdenaOsDiasPorContaPropria() throws {
        // A Edge Function já ordena a saída; o DTO só espelha o JSON como veio.
        let plano = try makeDTO().toDomain()
        #expect(plano.treinos.map(\.diaIndex) == [2, 1])
    }

    @Test func exercicioSemIdGanhaUmIdGerado() throws {
        let plano = try makeDTO().toDomain()
        let semId = plano.treinos.first { $0.diaIndex == 2 }?.exercicios.first
        #expect(semId?.id.isEmpty == false)
    }

    @Test func exercicioComIdPreservaOId() throws {
        let plano = try makeDTO().toDomain()
        let comId = plano.treinos.first { $0.diaIndex == 1 }?.exercicios.first
        #expect(comId?.id == "abc")
    }

    @Test func parseiaDataComMilissegundos() throws {
        let plano = try makeDTO(generatedAt: "2026-09-27T10:00:00.000Z").toDomain()
        #expect(plano.geradoEm.timeIntervalSince1970 > 0)
    }

    @Test func parseiaDataSemMilissegundos() throws {
        let plano = try makeDTO(generatedAt: "2026-09-27T10:00:00Z").toDomain()
        #expect(plano.geradoEm.timeIntervalSince1970 > 0)
    }

    @Test func statusDesconhecidoLancaRespostaInvalida() {
        #expect(throws: PlanoErro.respostaInvalida) {
            try makeDTO(status: "quem_sabe").toDomain()
        }
    }

    @Test func objetivoDesconhecidoLancaRespostaInvalida() {
        #expect(throws: PlanoErro.respostaInvalida) {
            try makeDTO(goal: "invalido").toDomain()
        }
    }

    @Test func nivelDesconhecidoLancaRespostaInvalida() {
        #expect(throws: PlanoErro.respostaInvalida) {
            try makeDTO(level: "invalido").toDomain()
        }
    }

    @Test func dataInvalidaLancaRespostaInvalida() {
        #expect(throws: PlanoErro.respostaInvalida) {
            try makeDTO(generatedAt: "não é uma data").toDomain()
        }
    }

    @Test func decodificaOJsonRealDaEdgeFunction() throws {
        let json = Data("""
        {
          "plan": {
            "version": 1, "status": "active", "generatedAt": "2026-09-27T10:00:00.000Z",
            "goal": "forca", "level": "avancado", "daysPerWeek": 1,
            "days": [{"dayIndex":1,"focus":"Full body","exercises":[
              {"order":1,"name":"Levantamento terra","sets":5,"reps":"5","loadKg":100,"restSeconds":180,"notes":null}
            ]}]
          },
          "meta": {"fallbackUsed": false, "retries": 0, "latencyMs": 4213}
        }
        """.utf8)
        let response = try JSONDecoder().decode(GeneratePlanResponseDTO.self, from: json)
        let plano = try response.plan.toDomain()
        #expect(plano.treinos.first?.exercicios.first?.nome == "Levantamento terra")
        #expect(response.meta.latencyMs == 4213)
        #expect(response.meta.fallbackUsed == false)
    }
}
