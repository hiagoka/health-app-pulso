import Foundation
import Testing
@testable import Pulso

struct SetEntryTests {
    private func exercicio(repsAlvo: String = "8-10", cargaAlvoKg: Double = 40) -> Exercicio {
        Exercicio(
            id: "1", ordem: 1, nome: "Supino", series: 3, repsAlvo: repsAlvo,
            cargaAlvoKg: cargaAlvoKg, descansoSegundos: 60, observacoes: nil
        )
    }

    @Test func comecaComACargaEOComecoDoAlvo() {
        let entrada = SetEntry(exercicio: exercicio(cargaAlvoKg: 42.5))
        #expect(entrada.cargaKg == 42.5)
        #expect(entrada.repeticoes == 8)
    }

    @Test func repeteASerieAnterior() {
        let anterior = RegistroSerie(
            id: "r", exercicioId: "1", numero: 1, cargaKg: 45, repeticoes: 9, rpe: 8, completedAt: .now
        )
        let entrada = SetEntry(exercicio: exercicio(), anterior: anterior)
        #expect(entrada.cargaKg == 45)
        #expect(entrada.repeticoes == 9)
    }

    @Test func aCargaAceitaPassaNaFrenteDaSerieAnterior() {
        let anterior = RegistroSerie(
            id: "r", exercicioId: "1", numero: 1, cargaKg: 45, repeticoes: 9, rpe: 3, completedAt: .now
        )
        let entrada = SetEntry(exercicio: exercicio(), anterior: anterior, cargaAceita: 49)
        #expect(entrada.cargaKg == 49)
        #expect(entrada.repeticoes == 9)
    }

    @Test func cargaAcimaDeMilNaoGanhaSeparadorDeMilhar() {
        #expect(SetEntry(exercicio: exercicio(cargaAlvoKg: 1000)).cargaKg == 1000)
    }

    @Test(arguments: ["42,5", "42.5"])
    func aceitaVirgulaEPonto(texto: String) {
        var entrada = SetEntry(exercicio: exercicio())
        entrada.cargaText = texto
        #expect(entrada.cargaKg == 42.5)
    }

    @Test func cargaVaziaNaoVale() {
        var entrada = SetEntry(exercicio: exercicio())
        entrada.cargaText = ""
        #expect(entrada.cargaKg == nil)
        entrada.aumentarCarga()
        #expect(entrada.cargaKg == 40)
    }

    @Test func cargaSobeEDesceSemPassarDeZero() {
        var entrada = SetEntry(exercicio: exercicio(cargaAlvoKg: 1))
        entrada.aumentarCarga()
        #expect(entrada.cargaKg == 2)
        for _ in 1...3 { entrada.diminuirCarga() }
        #expect(entrada.cargaKg == 0)
        entrada.aumentarCarga()
        #expect(entrada.cargaKg == 1)
        entrada.cargaText = "40"
        entrada.aumentarCarga()
        #expect(entrada.cargaKg == 42.5)
    }

    @Test(arguments: [("8-10", 8), ("30-45s", 30), ("12", 12), ("até a falha", 1)])
    func primeiroToqueTrazOComecoDoAlvo(repsAlvo: String, esperado: Int) {
        var entrada = SetEntry(exercicio: exercicio(repsAlvo: repsAlvo))
        entrada.repeticoesText = ""
        entrada.aumentarRepeticoes()
        #expect(entrada.repeticoes == esperado)
    }

    @Test func passoEmSegundosEDeCinco() {
        var entrada = SetEntry(exercicio: exercicio(repsAlvo: "30-45s"))
        entrada.aumentarRepeticoes()
        #expect(entrada.repeticoes == 35)
    }

    @Test func repeticoesNaoDescemDeUma() {
        var entrada = SetEntry(exercicio: exercicio(repsAlvo: "1"))
        entrada.diminuirRepeticoes()
        entrada.diminuirRepeticoes()
        #expect(entrada.repeticoes == 1)
    }
}
