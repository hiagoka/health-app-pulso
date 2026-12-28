import Testing
@testable import Pulso

struct WorkoutVoiceTests {
    @Test(arguments: [
        (1, 4, 0, 12, "Bora começar."),
        (2, 4, 1, 12, "Pegou o ritmo."),
        (3, 4, 2, 12, "Mais uma."),
        (4, 4, 3, 12, "Fecha essa."),
        (1, 4, 4, 12, "Exercício novo."),
        (3, 4, 6, 12, "Passou da metade."),
        (4, 4, 11, 12, "Última. Capricha."),
        (1, 1, 0, 1, "Bora começar."),
    ])
    func fraseAcompanhaOMomento(numero: Int, series: Int, feitas: Int, total: Int, esperada: String) {
        #expect(WorkoutVoice.serie(numero: numero, de: series, feitas: feitas, total: total) == esperada)
    }

    @Test func descansoAvisaQuandoFaltaUma() {
        #expect(WorkoutVoice.descanso(faltam: 1) == "Respira. Falta uma.")
        #expect(WorkoutVoice.descanso(faltam: 5) == "Respira.")
    }
}
