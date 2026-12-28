import Foundation
import Testing
@testable import Pulso

struct WorkoutDisplayTests {
    private func registro(kg: Double, reps: Int = 10, rpe: Int? = nil) -> RegistroSerie {
        RegistroSerie(
            id: UUID().uuidString, exercicioId: "1", numero: 1,
            cargaKg: kg, repeticoes: reps, rpe: rpe, completedAt: .now
        )
    }

    @Test func cargaZeroViraPesoDoCorpo() {
        #expect(registro(kg: 0).cargaDisplay == "Peso do corpo")
        #expect([registro(kg: 0), registro(kg: 0)].faixaCargaDisplay == "Peso do corpo")
    }

    @Test func faixaDeCargaMostraMenorEMaior() {
        #expect([registro(kg: 40), registro(kg: 40)].faixaCargaDisplay == "40 kg")
        #expect([registro(kg: 45), registro(kg: 40)].faixaCargaDisplay == "40 a 45 kg")
    }

    @Test func rpeMedioIgnoraSeriesSemRPE() {
        #expect([registro(kg: 40)].rpeMedioDisplay == nil)
        #expect([registro(kg: 40, rpe: 7), registro(kg: 40), registro(kg: 40, rpe: 9)].rpeMedioDisplay == "8")
    }

    @Test func cronometroUsaMinutosESegundos() {
        #expect(TimeInterval(90).cronometroDisplay == "01:30")
        #expect(TimeInterval(-5).cronometroDisplay == "00:00")
    }
}
