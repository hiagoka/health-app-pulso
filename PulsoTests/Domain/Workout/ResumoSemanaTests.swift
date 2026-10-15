import Foundation
import Testing
@testable import Pulso

struct ResumoSemanaTests {
    private let inicio = Date(timeIntervalSince1970: 1_000_000)

    private func plano() -> Plano {
        var plano = Plano.exemplo
        plano.geradoEm = inicio
        return plano
    }

    private func registro(_ numero: Int, exercicioId: String, carga: Double, reps: Int, rpe: Int?) -> RegistroSerie {
        RegistroSerie(
            id: "\(exercicioId)-\(numero)", exercicioId: exercicioId, numero: numero,
            cargaKg: carga, repeticoes: reps, rpe: rpe, completedAt: inicio
        )
    }

    private func sessao(
        id: String = "s", dia: Int, fim: TimeInterval?, registros: [RegistroSerie] = []
    ) -> SessaoTreino {
        SessaoTreino(
            id: id, diaIndex: dia, iniciadaEm: inicio.addingTimeInterval(10),
            concluidaEm: fim.map { inicio.addingTimeInterval($0) }, registros: registros
        )
    }

    @Test func semSessoesNenhumDiaConcluidoESemDados() {
        let resumo = ResumoSemana(plano: plano(), sessoes: [])
        #expect(resumo.treinosConcluidos == 0)
        #expect(resumo.treinosPlanejados == 3)
        #expect(resumo.temDados == false)
        #expect(resumo.dias.map(\.diaIndex) == [1, 2, 3])
        #expect(resumo.dias.allSatisfy { !$0.concluido && $0.exercicios.isEmpty })
    }

    @Test func diaConcluidoTrazUmaLinhaPorExercicioDoPlano() {
        let sessoes = [sessao(dia: 1, fim: 600, registros: [
            registro(1, exercicioId: "1", carga: 40, reps: 10, rpe: 6),
            registro(2, exercicioId: "1", carga: 42.5, reps: 8, rpe: 8),
        ])]
        let resumo = ResumoSemana(plano: plano(), sessoes: sessoes)

        #expect(resumo.treinosConcluidos == 1)
        #expect(resumo.temDados)
        let dia1 = resumo.dias[0]
        #expect(dia1.concluido)
        #expect(dia1.exercicios.map(\.nome) == ["Supino reto", "Tríceps corda"])

        let supino = dia1.exercicios[0]
        #expect(supino.seriesPlanejadas == 4)
        #expect(supino.seriesFeitas == 2)
        #expect(supino.cargaMediaKg == 41.25)
        #expect(supino.repeticoesMedias == 9)
        #expect(supino.rpeMedio == 7)
    }

    @Test func exercicioSemRegistrosFicaComMediasNulas() {
        let sessoes = [sessao(dia: 1, fim: 600, registros: [
            registro(1, exercicioId: "1", carga: 40, reps: 10, rpe: nil),
        ])]
        let triceps = ResumoSemana(plano: plano(), sessoes: sessoes).dias[0].exercicios[1]
        #expect(triceps.seriesFeitas == 0)
        #expect(triceps.cargaMediaKg == nil)
        #expect(triceps.repeticoesMedias == nil)
        #expect(triceps.rpeMedio == nil)
    }

    @Test func rpeMedioIgnoraSeriesSemRpe() {
        let sessoes = [sessao(dia: 1, fim: 600, registros: [
            registro(1, exercicioId: "1", carga: 40, reps: 10, rpe: 9),
            registro(2, exercicioId: "1", carga: 40, reps: 10, rpe: nil),
        ])]
        #expect(ResumoSemana(plano: plano(), sessoes: sessoes).dias[0].exercicios[0].rpeMedio == 9)
    }

    @Test func sessaoNaoConcluidaNaoConta() {
        let resumo = ResumoSemana(plano: plano(), sessoes: [sessao(dia: 1, fim: nil)])
        #expect(resumo.treinosConcluidos == 0)
    }

    @Test func sessaoConcluidaAntesDoPlanoNaoConta() {
        let resumo = ResumoSemana(plano: plano(), sessoes: [sessao(dia: 1, fim: -60)])
        #expect(resumo.treinosConcluidos == 0)
    }

    @Test func doisTreinosDoMesmoDiaUsamOMaisRecenteEContamUmaVez() {
        let antiga = sessao(id: "a", dia: 1, fim: 100, registros: [
            registro(1, exercicioId: "1", carga: 30, reps: 10, rpe: 5),
        ])
        let recente = sessao(id: "b", dia: 1, fim: 900, registros: [
            registro(1, exercicioId: "1", carga: 40, reps: 10, rpe: 7),
        ])
        let resumo = ResumoSemana(plano: plano(), sessoes: [recente, antiga])

        #expect(resumo.treinosConcluidos == 1)
        #expect(resumo.dias[0].exercicios[0].cargaMediaKg == 40)
    }

    @Test func diasSaemOrdenadosPorIndice() {
        var plano = plano()
        plano.treinos.reverse()
        #expect(ResumoSemana(plano: plano, sessoes: []).dias.map(\.diaIndex) == [1, 2, 3])
    }
}
