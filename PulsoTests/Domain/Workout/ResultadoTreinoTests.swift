import Foundation
import Testing
@testable import Pulso

struct ResultadoTreinoTests {
    private let inicio = Date(timeIntervalSince1970: 1_800_000_000)
    private let treino = Treino(diaIndex: 1, foco: "Peito", exercicios: [
        Exercicio(id: "a", ordem: 1, nome: "Supino", series: 2, repsAlvo: "8-10", cargaAlvoKg: 40, descansoSegundos: 60, observacoes: nil),
        Exercicio(id: "b", ordem: 2, nome: "Flexão", series: 1, repsAlvo: "8-10", cargaAlvoKg: 0, descansoSegundos: 60, observacoes: nil),
    ])

    private func sessao(_ id: String, diasAtras: Double = 0, _ series: [(String, Double, Int)], rpe: Int? = nil) -> SessaoTreino {
        let comeco = inicio.addingTimeInterval(-diasAtras * 86_400)
        return SessaoTreino(
            id: id, diaIndex: 1, iniciadaEm: comeco, concluidaEm: comeco.addingTimeInterval(20 * 60),
            registros: series.enumerated().map { indice, serie in
                RegistroSerie(
                    id: "\(id)-\(indice)", exercicioId: serie.0, numero: indice + 1,
                    cargaKg: serie.1, repeticoes: serie.2, rpe: rpe, completedAt: comeco
                )
            }
        )
    }

    private func resultado(_ atual: SessaoTreino, _ historico: [SessaoTreino] = []) -> ResultadoTreino {
        ResultadoTreino(treino: treino, sessao: atual, historico: historico)
    }

    @Test func primeiroTreinoNaoTemComparacaoNemRecorde() {
        let atual = sessao("hoje", [("a", 40, 10), ("a", 40, 10), ("b", 0, 12)], rpe: 8)
        let r = resultado(atual, [atual])
        #expect(r.volumeKg == 800)
        #expect(r.minutos == 20)
        #expect(r.esforcoMedio == 8)
        #expect(r.completo)
        #expect(r.volumeAMaisKg == nil)
        #expect(r.recordes.isEmpty)
    }

    @Test func treinoPelaMetadeNaoEstaCompleto() {
        let r = resultado(sessao("hoje", [("a", 40, 10)]))
        #expect(r.completo == false)
        #expect(r.seriesPlanejadas == 3)
    }

    @Test func comparaComOUltimoTreinoDosMesmosExercicios() {
        let atual = sessao("hoje", [("a", 40, 10), ("a", 40, 10)])
        let historico = [
            sessao("antigo", diasAtras: 14, [("a", 40, 1)]),
            sessao("ultimo", diasAtras: 7, [("a", 40, 9), ("a", 40, 9)]),
            sessao("outro", diasAtras: 2, [("c", 10, 1)]),
        ]
        #expect(resultado(atual, historico).volumeAMaisKg == 80)
    }

    @Test func volumeIgualOuMenorNaoAparece() {
        let atual = sessao("hoje", [("a", 40, 10)])
        #expect(resultado(atual, [sessao("x", diasAtras: 7, [("a", 40, 10)])]).volumeAMaisKg == nil)
        #expect(resultado(atual, [sessao("x", diasAtras: 7, [("a", 50, 10)])]).volumeAMaisKg == nil)
    }

    @Test func recordeEPassarAMaiorCargaDeSempre() {
        let historico = [
            sessao("x", diasAtras: 7, [("a", 40, 10), ("b", 0, 12)]),
            sessao("y", diasAtras: 30, [("a", 45, 5)]),
        ]
        #expect(resultado(sessao("hoje", [("a", 47.5, 5), ("b", 0, 20)]), historico).recordes == ["a"])
        #expect(resultado(sessao("hoje", [("a", 45, 12)]), historico).recordes.isEmpty)
    }

    @Test func intensidadeEAMediaDeCadaExercicio() {
        #expect(resultado(sessao("hoje", [("a", 40, 10), ("a", 20, 10), ("b", 15, 10)])).intensidades == [1, 0.5])
        #expect(resultado(sessao("hoje", [("a", 0, 5), ("b", 0, 10)])).intensidades == [0.5, 1])
    }

    @Test func treinoCurtoContaAoMenosUmMinuto() {
        var atual = sessao("hoje", [("a", 40, 10)])
        atual.concluidaEm = atual.iniciadaEm.addingTimeInterval(10)
        #expect(resultado(atual).minutos == 1)
    }

    @Test func exercicioQueVoltouAoPlanoComparaComAMarcaAntiga() {
        var antiga = sessao("antes", diasAtras: 30, [("id-velho", 50, 8)])
        antiga.nomes = ["id-velho": "supino"]
        #expect(resultado(sessao("hoje", [("a", 45, 8)]), [antiga]).recordes.isEmpty)
        #expect(resultado(sessao("hoje", [("a", 55, 8)]), [antiga]).recordes == ["a"])
    }
}
