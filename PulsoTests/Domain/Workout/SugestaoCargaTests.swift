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

    @Test(arguments: [(1, 55.0), (4, 55), (5, 52.5), (6, 52.5), (9, 47.5), (10, 45)])
    func mudaConformeOEsforco(rpe: Int, esperado: Double) {
        let sugestao = sugerir(50, rpe: rpe)
        #expect(sugestao?.cargaKg == esperado)
        #expect(sugestao?.sobe == (esperado > 50))
    }

    @Test(arguments: [7, 8, nil])
    func esforcoBomOuSemNotaNaoSugereNada(rpe: Int?) {
        #expect(sugerir(50, rpe: rpe) == nil)
    }

    @Test(arguments: [
        (40.0, 3, 42.5), (40, 10, 37.5), (42.5, 3, 45), (44, 3, 47.5), (44, 9, 42.5), (100, 3, 110),
        (20, 3, 22.5), (20, 10, 18), (22.5, 9, 20), (14, 3, 15), (10.5, 9, 10), (5, 3, 6), (5, 9, 4),
    ])
    func soSugerePesosQueExistemNaAcademia(carga: Double, rpe: Int, esperado: Double) {
        #expect(sugerir(carga, rpe: rpe)?.cargaKg == esperado)
    }

    @Test func seOProximoPesoForUmPuloGrandeSoSugereQuandoSobrouMuito() {
        #expect(sugerir(5, rpe: 6) == nil)
        #expect(sugerir(20, rpe: 6) == nil)
        #expect(sugerir(10, rpe: 6)?.cargaKg == 11)
        #expect(sugerir(25, rpe: 6)?.cargaKg == 27.5)
        #expect(sugerir(1, rpe: 10) == nil) // não há menos que isso
    }

    @Test func semCumprirAsRepeticoesNaoSobeEDesceMais() {
        #expect(sugerir(50, rpe: 5, reps: 7) == nil)
        #expect(sugerir(50, rpe: 9, reps: 7)?.cargaKg == 45)
    }

    @Test func comDorNaoSobeMasDesce() {
        #expect(sugerir(50, rpe: 2, podeSubir: false) == nil)
        #expect(sugerir(50, rpe: 10, podeSubir: false)?.cargaKg == 45)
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
