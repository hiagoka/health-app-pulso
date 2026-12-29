import Foundation
import Testing
@testable import Pulso

struct ProgressVoiceTests {
    @Test(arguments: [
        (0, 0, "Bora abrir a semana?"),
        (0, 3, "Bora abrir a semana?"),
        (1, 0, "A semana já começou bem."),
        (3, 2, "1 a mais que na semana passada."),
        (2, 2, "Empatou com a semana passada."),
        (1, 2, "Falta 1 para empatar com a semana passada."),
        (1, 4, "Faltam 3 para empatar com a semana passada."),
    ])
    func comparaComASemanaPassada(treinos: Int, anterior: Int, esperado: String) {
        #expect(ProgressVoice.semana(treinos: treinos, anterior: anterior) == esperado)
    }

    @Test func volumeMudaParaToneladasAPartirDeDezMil() {
        #expect(9_999.0.volumeDisplay.hasSuffix("kg"))
        #expect(10_000.0.volumeDisplay == "10 t")
    }
}
