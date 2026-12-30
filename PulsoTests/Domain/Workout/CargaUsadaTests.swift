import Foundation
import Testing
@testable import Pulso

struct CargaUsadaTests {
    private func sessao(_ dia: Double, _ series: [(id: String, kg: Double, reps: Int)], nomes: [String: String]? = nil) -> SessaoTreino {
        let inicio = Date(timeIntervalSince1970: dia * 86_400)
        return SessaoTreino(
            id: "\(dia)", diaIndex: 1, iniciadaEm: inicio, concluidaEm: nil,
            registros: series.enumerated().map { indice, serie in
                RegistroSerie(
                    id: "\(indice)", exercicioId: serie.id, numero: indice + 1, cargaKg: serie.kg, repeticoes: serie.reps,
                    rpe: nil, completedAt: inicio
                )
            },
            nomes: nomes
        )
    }

    @Test func ficaAUltimaVezDeCadaExercicioComACargaMaisUsada() {
        let sessoes = [
            sessao(1, [("velho", 30, 10)], nomes: ["velho": "Supíno"]),
            sessao(2, [("a", 10, 12), ("a", 10, 11), ("a", 20, 12), ("b", 0, 30)], nomes: ["a": "Supino", "b": "Prancha"]),
        ]
        #expect(sessoes.cargasUsadas(plano: nil) == [CargaUsada(nome: "Supino", cargaKg: 10, repeticoes: 11)])
    }

    @Test func oNomeVemDoPlanoQuandoOTreinoNaoGuardou() {
        let exercicio = Plano.exemplo.treinos[0].exercicios[0]
        let sessoes = [sessao(1, [(exercicio.id, 40, 8), (exercicio.id, 42.5, 8), ("sumiu", 9, 9)])]
        // No empate, a mais leve. Sem nome, não dá para comparar.
        #expect(sessoes.cargasUsadas(plano: .exemplo) == [CargaUsada(nome: exercicio.nome, cargaKg: 40, repeticoes: 8)])
    }

    @Test func oPedidoLevaAsRespostasEOsPesosNoMesmoJSON() throws {
        let onboarding = OnboardingData(objetivo: .forca, nivel: .iniciante, diasDisponiveis: 2, equipamento: [.halteres])
        let pedido = GeneratePlanRequestDTO(
            onboarding: onboarding, cargas: Array(repeating: CargaUsada(nome: "Supino", cargaKg: 10, repeticoes: 12), count: 50)
        )
        let json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(pedido)) as? [String: Any])
        #expect(json["objetivo"] as? String == "forca")
        let historico = try #require(json["historico"] as? [[String: Any]])
        #expect(historico.count == 40)
        #expect(historico[0]["nome"] as? String == "Supino")
        #expect(historico[0]["cargaKg"] as? Double == 10)
    }
}
