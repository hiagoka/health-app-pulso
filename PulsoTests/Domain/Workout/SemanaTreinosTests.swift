import Foundation
import Testing
@testable import Pulso

struct SemanaTreinosTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
    /// Quarta-feira.
    private let agora = Date(timeIntervalSince1970: 1_789_560_000)

    private func sessao(dia: Int, diasAtras: Double, concluida: Bool = true, comSerie: Bool = true) -> SessaoTreino {
        let data = agora.addingTimeInterval(-diasAtras * 86_400)
        let serie = RegistroSerie(
            id: UUID().uuidString, exercicioId: "1", numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: data
        )
        return SessaoTreino(
            id: UUID().uuidString, diaIndex: dia, iniciadaEm: data,
            concluidaEm: concluida ? data : nil, registros: comSerie ? [serie] : []
        )
    }

    private func semana(_ sessoes: [SessaoTreino]) -> SemanaTreinos {
        SemanaTreinos(plano: .exemplo, sessoes: sessoes, agora: agora, calendar: calendar)
    }

    @Test func semSessoesOProximoEOPrimeiroDia() {
        #expect(semana([]) == SemanaTreinos(diasConcluidos: [], diaEmAndamento: nil, proximoDia: 1))
    }

    @Test func pulaOsDiasJaFeitosNaSemana() {
        let resultado = semana([sessao(dia: 1, diasAtras: 1)])
        #expect(resultado.diasConcluidos == [1])
        #expect(resultado.proximoDia == 2)
    }

    @Test func treinoDaSemanaPassadaNaoConta() {
        let resultado = semana([sessao(dia: 1, diasAtras: 7)])
        #expect(resultado.diasConcluidos.isEmpty)
        #expect(resultado.proximoDia == 1)
    }

    @Test func treinoFeitoAntesDoPlanoNovoNaoConta() {
        var plano = Plano.exemplo
        plano.comecouEm = agora.addingTimeInterval(-86_400 * 1.5)
        let resultado = SemanaTreinos(
            plano: plano, sessoes: [sessao(dia: 1, diasAtras: 2), sessao(dia: 2, diasAtras: 1)],
            agora: agora, calendar: calendar
        )
        #expect(resultado.diasConcluidos == [2])
    }

    @Test func treinoEmAndamentoTemPrioridade() {
        let resultado = semana([sessao(dia: 3, diasAtras: 0, concluida: false)])
        #expect(resultado.diaEmAndamento == 3)
        #expect(resultado.proximoDia == 3)
    }

    @Test func sessaoAbertaSemSeriesNaoEstaEmAndamento() {
        let resultado = semana([sessao(dia: 3, diasAtras: 0, concluida: false, comSerie: false)])
        #expect(resultado.diaEmAndamento == nil)
        #expect(resultado.proximoDia == 1)
    }

    @Test func treinoAbandonadoNaoPrendeASemana() {
        let resultado = semana([
            sessao(dia: 3, diasAtras: 21, concluida: false),
            sessao(dia: 1, diasAtras: 0),
        ])
        #expect(resultado.diaEmAndamento == nil)
        #expect(resultado.proximoDia == 2)
    }

    @Test func concluirSemNenhumaSerieNaoContaComoFeito() {
        let resultado = semana([sessao(dia: 1, diasAtras: 0, comSerie: false)])
        #expect(resultado.diasConcluidos.isEmpty)
        #expect(resultado.proximoDia == 1)
    }

    @Test func semanaCompletaNaoTemProximo() {
        let resultado = semana((1...3).map { sessao(dia: $0, diasAtras: 0) })
        #expect(resultado.diasConcluidos == [1, 2, 3])
        #expect(resultado.proximoDia == nil)
    }

    private func comOrdem(_ dias: [Int], diasAtras: Double = 0, _ sessoes: [SessaoTreino] = []) -> SemanaTreinos {
        SemanaTreinos(
            plano: .exemplo, sessoes: sessoes,
            ordem: OrdemSemana(dias: dias, em: agora.addingTimeInterval(-diasAtras * 86_400)),
            agora: agora, calendar: calendar
        )
    }

    @Test func aOrdemDaPessoaDizOProximo() {
        #expect(comOrdem([3, 1, 2]).proximoDia == 3)
        #expect(comOrdem([3, 1, 2]).emOrdem([1, 2, 3]) == [3, 1, 2])
        #expect(comOrdem([3, 2, 1], [sessao(dia: 3, diasAtras: 0)]).proximoDia == 2)
    }

    /// Os números da tela são posições: 1, 2, 3 em qualquer ordem.
    @Test func aSequenciaPoeOsFeitosAntesEOProximoDepois() {
        #expect(semana([]).sequencia([1, 2, 3]) == [1, 2, 3])
        #expect(comOrdem([3, 1, 2]).sequencia([1, 2, 3]) == [3, 1, 2])
        #expect(comOrdem([3, 1, 2], [sessao(dia: 2, diasAtras: 0)]).sequencia([1, 2, 3]) == [2, 3, 1])
        #expect(comOrdem([3, 1, 2], [sessao(dia: 2, diasAtras: 0, concluida: false)]).sequencia([1, 2, 3]) == [2, 3, 1])
    }

    /// Um dia que voltou da pausa ou sumiu do plano não quebra a ordem.
    @Test func oQueNaoFoiOrdenadoVemDepois() {
        #expect(comOrdem([9, 3]).emOrdem([1, 2, 3]) == [3, 1, 2])
        #expect(comOrdem([9]).proximoDia == 1)
    }

    @Test func aOrdemValeSoNestaSemanaENestePlano() {
        #expect(comOrdem([3, 1, 2], diasAtras: 7).proximoDia == 1)
        var plano = Plano.exemplo
        plano.comecouEm = agora
        let antes = OrdemSemana(dias: [3, 1, 2], em: agora.addingTimeInterval(-60))
        #expect(SemanaTreinos(plano: plano, sessoes: [], ordem: antes, agora: agora, calendar: calendar).proximoDia == 1)
    }

    @Test func oTreinoEmAndamentoVemAntesDaOrdem() {
        #expect(comOrdem([3, 1, 2], [sessao(dia: 2, diasAtras: 0, concluida: false)]).proximoDia == 2)
    }

    @Test func minutosEstimadosArredondamParaCinco() {
        // 4 × (40 + 90) + 3 × (40 + 60) = 820 s, perto de 15 min.
        #expect(Plano.exemplo.treinos[0].minutosEstimados == 15)
        #expect(Plano.exemplo.treinos[0].totalSeries == 7)
    }
}
