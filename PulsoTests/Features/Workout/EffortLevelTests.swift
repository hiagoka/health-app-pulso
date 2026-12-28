import Testing
@testable import Pulso

struct EffortLevelTests {
    @Test func intensidadeSobeDeZeroAUm() {
        let intensidades = (1...10).map { EffortLevel(rpe: $0).intensidade }
        #expect(intensidades.first == 0)
        #expect(intensidades.last == 1)
        #expect(zip(intensidades, intensidades.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test(arguments: [(1, "Muito leve"), (4, "Leve"), (5, "Moderado"), (8, "Pesado"), (9, "Quase no limite"), (10, "Esforço máximo")])
    func nomeAcompanhaANota(rpe: Int, esperado: String) {
        #expect(EffortLevel(rpe: rpe).nome == esperado)
    }

    @Test func notaForaDaEscalaFicaNaPonta() {
        #expect(EffortLevel(rpe: 0) == EffortLevel(rpe: 1))
        #expect(EffortLevel(rpe: 11) == EffortLevel(rpe: 10))
    }
}
