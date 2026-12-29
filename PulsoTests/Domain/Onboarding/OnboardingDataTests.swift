import Foundation
import Testing
@testable import Pulso

/// Os rawValue precisam bater exatamente com o backend (`domain/onboarding.ts`
/// da Edge Function generate-plan).
struct OnboardingDataTests {
    @Test func objetivoUsaSnakeCaseDoBackend() {
        #expect(Objetivo.allCases.map(\.rawValue)
            == ["perda_peso", "ganho_massa", "condicionamento", "forca", "saude_geral"])
    }

    @Test func nivelUsaOsValoresDoBackend() {
        #expect(Nivel.allCases.map(\.rawValue) == ["iniciante", "intermediario", "avancado"])
    }

    @Test func equipamentoUsaSnakeCaseDoBackend() {
        #expect(Equipamento.allCases.map(\.rawValue) == [
            "nenhum", "halteres", "barra_anilhas", "maquinas_academia", "elasticos", "kettlebell",
        ])
    }

    @Test func codificaNoFormatoEsperadoPelaEdgeFunction() throws {
        let data = OnboardingData(
            objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3,
            equipamento: [.halteres, .barraAnilhas]
        )
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(data))
        let dict = try #require(json as? [String: Any])
        #expect(dict["objetivo"] as? String == "ganho_massa")
        #expect(dict["nivel"] as? String == "intermediario")
        #expect(dict["diasDisponiveis"] as? Int == 3)
        #expect(dict["equipamento"] as? [String] == ["halteres", "barra_anilhas"])
        // Sem peso, o campo nem vai.
        #expect(dict["pesoKg"] == nil)
        #expect(dict["dor"] == nil)
    }

    @Test func pesoEDorVaoComONomeDaEdgeFunction() throws {
        let data = OnboardingData(
            objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.nenhum], pesoKg: 82.5,
            dor: "Dor no joelho"
        )
        let dict = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(data)) as? [String: Any])
        #expect(dict["pesoKg"] as? Double == 82.5)
        #expect(dict["dor"] as? String == "Dor no joelho")
    }

    @Test func decodificaERecodificaSemPerda() throws {
        let original = OnboardingData(
            objetivo: .saudeGeral, nivel: .avancado, diasDisponiveis: 7,
            equipamento: Equipamento.allCases
        )
        let decoded = try JSONDecoder().decode(
            OnboardingData.self, from: JSONEncoder().encode(original)
        )
        #expect(decoded == original)
    }

    @Test func valorDesconhecidoFalhaNaDecodificacao() {
        let json = Data(#"{"objetivo":"invalido","nivel":"iniciante","diasDisponiveis":3,"equipamento":["nenhum"]}"#.utf8)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(OnboardingData.self, from: json)
        }
    }
}
