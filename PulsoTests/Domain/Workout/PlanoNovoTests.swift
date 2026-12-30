import Foundation
import Testing
@testable import Pulso

struct PlanoNovoTests {
    private func exercicio(_ id: String, _ nome: String, reps: String = "10-12", carga: Double, emPausa: Bool? = nil) -> Exercicio {
        Exercicio(
            id: id, ordem: 1, nome: nome, series: 3, repsAlvo: reps, cargaAlvoKg: carga,
            descansoSegundos: 60, observacoes: nil, emPausa: emPausa
        )
    }

    private func plano(_ dias: [[Exercicio]]) -> Plano {
        var plano = Plano.exemplo
        plano.treinos = dias.enumerated().map { Treino(diaIndex: $0 + 1, foco: "Dia", exercicios: $1) }
        return plano
    }

    /// Como se a pessoa tivesse feito tudo com o peso do plano.
    private func usadas(_ plano: Plano) -> [CargaUsada] {
        plano.treinos.flatMap(\.exercicios).filter { $0.cargaAlvoKg > 0 }
            .map { CargaUsada(nome: $0.nome, cargaKg: $0.cargaAlvoKg, repeticoes: 10) }
    }

    @Test func cargaQueAPessoaNuncaUsouNaoPassaParaOPlanoNovo() {
        let atual = plano([[exercicio("a", "Supino", carga: 70), exercicio("b", "Remada", carga: 60)]])
        let chegou = plano([[exercicio("x", "Supino", carga: 30), exercicio("y", "Remada", carga: 25)]])
        #expect(chegou.herdando(de: atual, cargas: []).treinos[0].exercicios.map(\.cargaAlvoKg) == [30, 25])
        // Usou bem menos que o plano pedia: vale o que ela usou, mais um passo.
        let cargas = [CargaUsada(nome: "supino", cargaKg: 20, repeticoes: 10)]
        #expect(chegou.herdando(de: atual, cargas: cargas).treinos[0].exercicios[0].cargaAlvoKg == 22.5)
    }

    @Test func exercicioQueContinuaMantemIdECargaMesmoEmOutroDia() {
        let atual = plano([[exercicio("a", "Supino reto", carga: 40)], [exercicio("b", "Remada", carga: 30)]])
        let novo = plano([[exercicio("x", "Leg press", carga: 80)], [exercicio("y", " supino Reto", carga: 20)]])
            .herdando(de: atual, cargas: usadas(atual))
        #expect(novo.treinos[0].exercicios[0].id == "x")
        #expect(novo.treinos[0].exercicios[0].cargaAlvoKg == 80)
        #expect(novo.treinos[1].exercicios[0].id == "a")
        #expect(novo.treinos[1].exercicios[0].cargaAlvoKg == 40)
        #expect(novo.comecouEm != nil)
    }

    @Test func comMaisRepeticoesACargaAntigaNaoSobe() {
        let atual = plano([[exercicio("a", "Supino", reps: "3-5", carga: 80), exercicio("b", "Remada", reps: "3-5", carga: 30)]])
        let novo = plano([[exercicio("x", "Supino", reps: "12-15", carga: 45), exercicio("y", "Remada", reps: "12-15", carga: 50)]])
            .herdando(de: atual, cargas: usadas(atual))
        #expect(novo.treinos[0].exercicios.map(\.cargaAlvoKg) == [45, 30])
    }

    @Test func cargaQuebradaDoPlanoAntigoViraPesoDaAcademia() {
        let atual = plano([[exercicio("a", "Supino", carga: 10.5), exercicio("b", "Remada", carga: 21)]])
        let novo = plano([[exercicio("x", "Supino", carga: 10), exercicio("y", "Remada", carga: 20)]]).herdando(de: atual, cargas: usadas(atual))
        #expect(novo.treinos[0].exercicios.map(\.cargaAlvoKg) == [10, 20])
    }

    @Test func exercicioEmPausaPorDorContinuaEmPausa() {
        var atual = plano([[exercicio("a", "Supino", carga: 40, emPausa: true)]])
        atual.treinos[0].exercicios[0].pausadoEm = .distantPast
        let novo = plano([[exercicio("x", "Supino", carga: 20)]]).herdando(de: atual, cargas: usadas(atual))
        #expect(novo.pausados.map(\.id) == ["a"])
        #expect(novo.pausados[0].pausadoEm == .distantPast)
    }

    @Test func oMesmoIdNuncaApareceDuasVezes() {
        let atual = plano([[exercicio("a", "Prancha", carga: 0)]])
        let novo = plano([[exercicio("x", "Prancha", carga: 0)], [exercicio("y", "Prancha", carga: 0)]])
            .herdando(de: atual, cargas: usadas(atual))
        #expect(novo.treinos.flatMap(\.exercicios).map(\.id) == ["a", "y"])
    }

    @Test func tempoEReconhecidoMesmoComTextoDepois() {
        #expect(exercicio("a", "Prancha lateral", reps: "20-30s por lado", carga: 0).alvoEmSegundos)
        #expect(exercicio("a", "Prancha", reps: "45s", carga: 0).alvoEmSegundos)
        #expect(!exercicio("a", "Afundo", reps: "10-12 por perna", carga: 0).alvoEmSegundos)
        #expect(!exercicio("a", "Afundo", reps: "10 reps", carga: 0).alvoEmSegundos)
    }
}
