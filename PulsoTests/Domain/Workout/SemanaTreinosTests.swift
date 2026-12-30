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

    private func comEscolha(_ dia: Int, diasAtras: Double = 0, _ sessoes: [SessaoTreino] = []) -> SemanaTreinos {
        SemanaTreinos(
            plano: .exemplo, sessoes: sessoes,
            escolha: EscolhaTreino(diaIndex: dia, em: agora.addingTimeInterval(-diasAtras * 86_400)),
            agora: agora, calendar: calendar
        )
    }

    @Test func oTreinoEscolhidoEOProximoAteSerFeito() {
        #expect(comEscolha(3).proximoDia == 3)
        #expect(comEscolha(3, [sessao(dia: 3, diasAtras: 0)]).proximoDia == 1)
    }

    @Test func aEscolhaValeSoNestaSemanaENestePlano() {
        #expect(comEscolha(3, diasAtras: 7).proximoDia == 1)
        #expect(comEscolha(9).proximoDia == 1)
        var plano = Plano.exemplo
        plano.comecouEm = agora
        let antes = EscolhaTreino(diaIndex: 3, em: agora.addingTimeInterval(-60))
        #expect(SemanaTreinos(plano: plano, sessoes: [], escolha: antes, agora: agora, calendar: calendar).proximoDia == 1)
    }

    @Test func oTreinoEmAndamentoVemAntesDaEscolha() {
        #expect(comEscolha(3, [sessao(dia: 2, diasAtras: 0, concluida: false)]).proximoDia == 2)
    }

    @Test func minutosEstimadosArredondamParaCinco() {
        // 4 × (40 + 90) + 3 × (40 + 60) = 820 s, perto de 15 min.
        #expect(Plano.exemplo.treinos[0].minutosEstimados == 15)
        #expect(Plano.exemplo.treinos[0].totalSeries == 7)
    }
}
