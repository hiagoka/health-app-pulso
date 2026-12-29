import Testing
@testable import Pulso

struct PlanVoiceTests {
    @Test(arguments: [
        (0, 1, "1 treino pela frente."),
        (0, 4, "4 treinos pela frente."),
        (1, 4, "Faltam 3 para fechar a semana."),
        (3, 4, "Falta 1 para fechar a semana."),
        (4, 4, "Semana fechada."),
    ])
    func dizOQueFaltaNaSemana(feitos: Int, total: Int, esperado: String) {
        #expect(PlanVoice.semana(feitos: feitos, total: total) == esperado)
    }
}
