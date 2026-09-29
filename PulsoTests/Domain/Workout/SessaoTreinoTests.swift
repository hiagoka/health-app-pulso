import Foundation
import Testing
@testable import Pulso

struct SessaoTreinoTests {
    private func registro(_ numero: Int, cargaKg: Double, reps: Int, rpe: Int? = nil, exercicioId: String = "ex-1") -> RegistroSerie {
        RegistroSerie(id: "r\(numero)", exercicioId: exercicioId, numero: numero, cargaKg: cargaKg, repeticoes: reps, rpe: rpe, completedAt: .now)
    }

    @Test func semRegistrosVolumeERpeSaoNeutros() {
        let sessao = SessaoTreino(id: "1", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil, registros: [])
        #expect(sessao.volumeTotalKg == 0)
        #expect(sessao.rpeMedio == nil)
        #expect(sessao.concluida == false)
    }

    @Test func volumeTotalSomaCargaVezesRepeticoes() {
        let sessao = SessaoTreino(
            id: "1", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil,
            registros: [registro(1, cargaKg: 40, reps: 10), registro(2, cargaKg: 42.5, reps: 8)]
        )
        let esperado: Double = 40 * 10 + 42.5 * 8
        #expect(sessao.volumeTotalKg == esperado)
    }

    @Test func rpeMedioIgnoraRegistrosSemRpe() {
        let sessao = SessaoTreino(
            id: "1", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil,
            registros: [registro(1, cargaKg: 40, reps: 10, rpe: 6), registro(2, cargaKg: 40, reps: 10, rpe: nil), registro(3, cargaKg: 40, reps: 10, rpe: 8)]
        )
        #expect(sessao.rpeMedio == 7)
    }

    @Test func duracaoSoExisteAposConcluir() {
        let inicio = Date()
        var sessao = SessaoTreino(id: "1", diaIndex: 1, iniciadaEm: inicio, concluidaEm: nil, registros: [])
        #expect(sessao.duracao == nil)
        sessao.concluidaEm = inicio.addingTimeInterval(600)
        #expect(sessao.duracao == 600)
        #expect(sessao.concluida)
    }

    @Test func registrosParaFiltraPorExercicio() {
        let sessao = SessaoTreino(
            id: "1", diaIndex: 1, iniciadaEm: .now, concluidaEm: nil,
            registros: [
                registro(1, cargaKg: 40, reps: 10, exercicioId: "a"),
                registro(1, cargaKg: 20, reps: 12, exercicioId: "b"),
            ]
        )
        #expect(sessao.registros(para: "a").count == 1)
        #expect(sessao.registros(para: "c").isEmpty)
    }
}
