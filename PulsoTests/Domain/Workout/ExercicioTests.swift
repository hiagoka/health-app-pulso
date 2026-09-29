import Testing
@testable import Pulso

struct ExercicioTests {
    private var exemplo: Exercicio {
        Exercicio(id: "1", ordem: 1, nome: "Supino reto", series: 3, repsAlvo: "8-10", cargaAlvoKg: 40, descansoSegundos: 90, observacoes: nil)
    }

    @Test func seriesPlanejadasTemUmaEntradaPorSerie() {
        let planejadas = exemplo.seriesPlanejadas
        #expect(planejadas.count == 3)
        #expect(planejadas.map(\.numero) == [1, 2, 3])
        #expect(planejadas.allSatisfy { $0.repsAlvo == "8-10" && $0.cargaAlvoKg == 40 })
    }

    @Test func semSeriesNaoGeraNenhumaPlanejada() {
        var exercicio = exemplo
        exercicio.series = 0
        #expect(exercicio.seriesPlanejadas.isEmpty)
    }

    @Test func repsAlvoComNumerosEhContadoEmRepeticoes() {
        #expect(exemplo.alvoEmSegundos == false)
    }

    @Test func repsAlvoTerminadoEmSEhContadoEmSegundos() {
        var exercicio = exemplo
        exercicio.repsAlvo = "30-45s"
        #expect(exercicio.alvoEmSegundos)

        exercicio.repsAlvo = "45s"
        #expect(exercicio.alvoEmSegundos)
    }
}
