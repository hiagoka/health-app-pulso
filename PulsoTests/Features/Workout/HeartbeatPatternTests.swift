import Testing
@testable import Pulso

struct HeartbeatPatternTests {
    @Test func mesmoTreinoRepeteODesenho() {
        #expect(HeartbeatPattern(intensidades: [1, 0.5], semente: "a") == HeartbeatPattern(intensidades: [1, 0.5], semente: "a"))
    }

    @Test func treinosIguaisEmDiasDiferentesTemDesenhosDiferentes() {
        #expect(HeartbeatPattern(intensidades: [1, 0.5], semente: "a") != HeartbeatPattern(intensidades: [1, 0.5], semente: "b"))
    }

    @Test(arguments: [0, 1, 2, 3, 4, 5, 8, 12])
    func sempreTemPoucasBatidasDentroDaLinha(exercicios: Int) {
        for semente in 0..<200 {
            let batidas = HeartbeatPattern(
                intensidades: (0..<exercicios).map { Double($0) / 12 }, semente: "\(semente)"
            ).batidas
            #expect((2...3).contains(batidas.count))
            #expect(batidas.allSatisfy { (0.45...1).contains($0.pico) && (0.1...0.85).contains($0.centro) })
            #expect(zip(batidas, batidas.dropFirst()).allSatisfy { $1.centro - $0.centro > 0.19 })
        }
    }
}
