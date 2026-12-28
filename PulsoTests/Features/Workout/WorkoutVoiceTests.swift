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

    @Test(arguments: [
        (149.0, nil),
        (150, "Tipo levantar uma moto."),
        (2_125, "Tipo levantar um rinoceronte."),
        (9_999, "Tipo levantar um elefante."),
        (15_400, "Tipo levantar 3 elefantes."),
    ])
    func comparacaoAcompanhaOVolume(kg: Double, esperada: String?) {
        #expect(WorkoutVoice.comparacao(volumeKg: kg) == esperada)
    }

    @Test func conclusaoSoDizQueFechouQuandoFechou() {
        #expect(WorkoutVoice.conclusao(fracaoFeita: 1, recordes: 0) == "Fechou o treino.")
        #expect(WorkoutVoice.conclusao(fracaoFeita: 0.7, recordes: 0) == "Boa. Passou da metade.")
        #expect(WorkoutVoice.conclusao(fracaoFeita: 0.2, recordes: 0) == "Valeu por aparecer.")
        #expect(WorkoutVoice.conclusao(fracaoFeita: 0.2, recordes: 1) == "Recorde novo!")
        #expect(WorkoutVoice.conclusao(fracaoFeita: 1, recordes: 2) == "2 recordes novos!")
    }
}
