import Foundation
import Testing
@testable import Pulso

struct SugestaoCargaTests {
    private func sugerir(
        _ carga: Double, rpe: Int?, reps: Int = 10, alvo: String = "8-10", podeSubir: Bool = true
    ) -> SugestaoCarga? {
        SugestaoCarga(
            exercicio: Exercicio(
                id: "1", ordem: 1, nome: "Supino", series: 3, repsAlvo: alvo,
                cargaAlvoKg: carga, descansoSegundos: 60, observacoes: nil
            ),
            serie: RegistroSerie(
                id: "r", exercicioId: "1", numero: 1, cargaKg: carga, repeticoes: reps, rpe: rpe, completedAt: .now
            ),
            podeSubir: podeSubir
        )
    }

    @Test(arguments: [(1, 55.0), (4, 55), (5, 54), (6, 52), (9, 48), (10, 46)])
    func mudaConformeOEsforco(rpe: Int, esperado: Double) {
        let sugestao = sugerir(50, rpe: rpe)
        #expect(sugestao?.cargaKg == esperado)
        #expect(sugestao?.sobe == (esperado > 50))
    }

    @Test(arguments: [7, 8, nil])
    func esforcoBomOuSemNotaNaoSugereNada(rpe: Int?) {
        #expect(sugerir(50, rpe: rpe) == nil)
    }

    @Test func pesosLevesAndamDeMeioQuiloEAoMenosUmPasso() {
        #expect(sugerir(5, rpe: 6)?.cargaKg == 5.5)
        #expect(sugerir(5, rpe: 9)?.cargaKg == 4.5)
        #expect(sugerir(10, rpe: 6)?.cargaKg == 11)
        #expect(sugerir(10.5, rpe: 9)?.cargaKg == 10)
        #expect(sugerir(0.5, rpe: 10) == nil) // não há menos que isso
    }

    @Test func semCumprirAsRepeticoesNaoSobeEDesceMais() {
        #expect(sugerir(50, rpe: 5, reps: 7) == nil)
        #expect(sugerir(50, rpe: 9, reps: 7)?.cargaKg == 45)
    }

    @Test func comDorNaoSobeMasDesce() {
        #expect(sugerir(50, rpe: 2, podeSubir: false) == nil)
        #expect(sugerir(50, rpe: 10, podeSubir: false)?.cargaKg == 46)
    }

    @Test func pesoDoCorpoTempoEAlvoSemNumeroFicamDeFora() {
        #expect(sugerir(0, rpe: 2) == nil)
        #expect(sugerir(10, rpe: 2, reps: 45, alvo: "30-45s") == nil)
        #expect(sugerir(50, rpe: 2, alvo: "até a falha") == nil)
    }

    @Test func comCargaMudaSoAqueleExercicio() throws {
        let novo = try #require(Plano.exemplo.comCarga(44, exercicioId: "1"))
        #expect(novo.treinos[0].exercicios[0].cargaAlvoKg == 44)
        #expect(novo.treinos[0].exercicios[1] == Plano.exemplo.treinos[0].exercicios[1])
        #expect(novo.geradoEm == Plano.exemplo.geradoEm)
        #expect(Plano.exemplo.comCarga(44, exercicioId: "nao-existe") == nil)
    }
}
