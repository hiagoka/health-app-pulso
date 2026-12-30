import Foundation
import Testing
@testable import Pulso

struct CalendarioSemanaTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        calendar.firstWeekday = 1
        return calendar
    }()
    /// Quarta-feira.
    private let agora = Date(timeIntervalSince1970: 1_789_560_000)

    private func sessao(dia: Int, diasAtras: Double) -> SessaoTreino {
        let data = agora.addingTimeInterval(-diasAtras * 86_400)
        let serie = RegistroSerie(
            id: UUID().uuidString, exercicioId: "1", numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: data
        )
        return SessaoTreino(id: UUID().uuidString, diaIndex: dia, iniciadaEm: data, concluidaEm: data, registros: [serie])
    }

    private func calendario(_ dias: Set<DiaSemana>, _ sessoes: [SessaoTreino] = [], plano: Plano = .exemplo) -> CalendarioSemana {
        let semana = SemanaTreinos(plano: plano, sessoes: sessoes, agora: agora, calendar: calendar)
        return CalendarioSemana(
            plano: plano, semana: semana, sessoes: sessoes, diasDeTreino: dias, agora: agora, calendar: calendar
        )
    }

    private func dias(_ calendario: CalendarioSemana, _ faltam: [Int], emAndamento: Int? = nil) -> [Int: DiaSemana] {
        calendario.datas(faltam, emAndamento: emAndamento).mapValues(calendario.diaSemana)
    }

    @Test func osTreinosEntramNosDiasEscolhidosNaOrdem() {
        let c = calendario([.quarta, .quinta, .sabado])
        #expect(dias(c, [3, 1, 2]) == [3: .quarta, 1: .quinta, 2: .sabado])
    }

    @Test func oQueNaoCabeMaisFicaSemDia() {
        let c = calendario([.segunda, .terca, .sexta])
        #expect(dias(c, [1, 2, 3]) == [1: .sexta])
    }

    @Test func oFeitoFicaNoDiaEmQueFoiFeito() {
        let c = calendario([.segunda, .quarta, .sexta], [sessao(dia: 1, diasAtras: 1)])
        #expect(dias(c, [2, 3]) == [1: .terca, 2: .quarta, 3: .sexta])
    }

    @Test func depoisDeTreinarHojeOProximoFicaParaOutroDia() {
        let c = calendario([.quarta, .quinta, .sexta], [sessao(dia: 1, diasAtras: 0)])
        #expect(dias(c, [2, 3]) == [1: .quarta, 2: .quinta, 3: .sexta])
    }

    @Test func oTreinoEmAndamentoOcupaHoje() {
        let c = calendario([.quarta, .quinta, .sexta])
        #expect(dias(c, [1, 2, 3], emAndamento: 2) == [2: .quarta, 1: .quinta, 3: .sexta])
    }

    /// Quem não marcou nada abre o app e já vê um treino para hoje.
    @Test func semDiasMarcadosOProximoFicaEmHoje() {
        #expect(dias(calendario([]), [2, 1, 3]) == [2: .quarta])
        #expect(dias(calendario([], [sessao(dia: 1, diasAtras: 0)]), [2, 3]) == [1: .quarta])
    }

    /// Marcar é livre: não precisa ser um dia para cada treino.
    @Test func podeMarcarMenosOuMaisDias() {
        #expect(dias(calendario([.quinta]), [1, 2, 3]) == [1: .quinta])
        #expect(dias(calendario([.quarta, .quinta, .sexta, .sabado]), [1, 2]) == [1: .quarta, 2: .quinta])
    }

    @Test func aSemanaComecaComoNoAparelho() {
        let c = calendario([])
        #expect(c.dias.map(c.diaSemana) == [.domingo, .segunda, .terca, .quarta, .quinta, .sexta, .sabado])
    }

    // MARK: Conflitos com dias de verdade

    private var plano: Plano {
        var plano = Plano.exemplo
        plano.treinos = [(1, "Supino reto"), (2, "Agachamento livre"), (3, "Desenvolvimento com halteres")].map { dia, nome in
            Treino(diaIndex: dia, foco: nome, exercicios: [
                Exercicio(
                    id: "\(dia)", ordem: 1, nome: nome, series: 3, repsAlvo: "10", cargaAlvoKg: 10,
                    descansoSegundos: nil, observacoes: nil
                ),
            ])
        }
        return plano
    }

    private func conflitos(_ dias: Set<DiaSemana>, repetidos: [Int: MusculosRepetidos] = [:]) -> [ConflitoOrdem] {
        let t = plano.treinos
        return ConflitoOrdem.em([t[0], t[2], t[1]], repetidos: repetidos, calendario: calendario(dias, plano: plano))
    }

    @Test func comDescansoNoMeioNaoHaConflito() {
        #expect(conflitos([.quarta, .quinta, .sexta]) == [
            .seguidos(plano.treinos[0], plano.treinos[2], [.ombros, .triceps]),
        ])
        #expect(conflitos([.quarta, .sexta, .sabado]).isEmpty)
    }

    @Test func oQueFoiTreinadoHojeContaParaAmanha() {
        let repetidos = [3: MusculosRepetidos(musculos: [.ombros], hoje: true)]
        let recente = ConflitoOrdem.recente(plano.treinos[2], MusculosRepetidos(musculos: [.ombros], hoje: true))
        #expect(conflitos([.quarta, .quinta, .sexta], repetidos: repetidos).contains(recente))
        #expect(!conflitos([.quarta, .sexta, .sabado], repetidos: repetidos).contains(recente))
    }
}
