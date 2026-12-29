import Foundation
import Testing
@testable import Pulso

struct EvolucaoCargaTests {
    private func pontos(_ cargas: Double...) -> [PontoEvolucao] {
        cargas.enumerated().map { i, carga in
            PontoEvolucao(data: Date(timeIntervalSince1970: Double(i) * 86_400), cargaMaximaKg: carga)
        }
    }

    @Test func semPontosNaoExiste() {
        #expect(EvolucaoCarga(pontos: []) == nil)
    }

    @Test func umTreinoSoNaoTemLinhaNemGanho() {
        let evolucao = EvolucaoCarga(pontos: pontos(40))
        #expect(evolucao?.temLinha == false)
        #expect(evolucao?.ganhoKg == 0)
    }

    /// Um treino mais leve no fim não apaga a marca nem vira perda.
    @Test func ganhoVaiDaPrimeiraCargaAteAMaior() {
        let evolucao = EvolucaoCarga(pontos: pontos(40, 50, 45))
        #expect(evolucao?.maior == 50)
        #expect(evolucao?.ganhoKg == 10)
        #expect(evolucao?.temLinha == true)
    }

    @Test func comecarMaisPesadoNaoDaGanhoNegativo() {
        #expect(EvolucaoCarga(pontos: pontos(50, 40))?.ganhoKg == 0)
    }
}
