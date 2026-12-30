import Foundation
import Testing
@testable import Pulso

struct OrganizacaoSemanaTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        calendar.firstWeekday = 1
        return calendar
    }()
    /// Quarta-feira.
    private let agora = Date(timeIntervalSince1970: 1_789_560_000)

    private var plano: Plano {
        var plano = Plano.exemplo
        plano.treinos = [
            (1, "Supino reto"), (2, "Agachamento livre"), (3, "Desenvolvimento com halteres"), (4, "Rosca direta"),
        ].map { dia, nome in
            Treino(diaIndex: dia, foco: nome, exercicios: [
                Exercicio(
                    id: "\(dia)", ordem: 1, nome: nome, series: 3, repsAlvo: "10", cargaAlvoKg: 10,
                    descansoSegundos: nil, observacoes: nil
                ),
            ])
        }
        return plano
    }

    private func treino(_ dia: Int) -> Treino { plano.treinos[dia - 1] }

    private func organizacao(_ dias: Set<DiaSemana>, ordem: [Int] = [], emAndamento: Int? = nil) -> OrganizacaoSemana {
        let semana = SemanaTreinos(diasConcluidos: [], diaEmAndamento: emAndamento, proximoDia: emAndamento ?? 1, ordem: ordem)
        let calendario = CalendarioSemana(
            plano: plano, semana: semana, sessoes: [], diasDeTreino: dias, agora: agora, calendar: calendar
        )
        return OrganizacaoSemana(plano: plano, semana: semana, calendario: calendario)
    }

    /// Como a semana fica depois da mudança: dia do plano por dia da semana.
    private func depois(_ mudanca: OrganizacaoSemana.Mudanca, emAndamento: Int? = nil) -> [DiaSemana: Int] {
        onde(organizacao(mudanca.dias, ordem: mudanca.ordem.map(\.diaIndex), emAndamento: emAndamento))
    }

    private func onde(_ organizacao: OrganizacaoSemana) -> [DiaSemana: Int] {
        organizacao.calendario.dias.reduce(into: [:]) { resultado, data in
            resultado[organizacao.calendario.diaSemana(data)] = organizacao.treino(em: data)?.diaIndex
        }
    }

    private func data(_ dia: DiaSemana, em organizacao: OrganizacaoSemana) -> Date {
        organizacao.calendario.dias[dia.rawValue - 1]
    }

    @Test func trocarSoMexeNosDoisTreinos() {
        let o = organizacao([.quarta, .quinta, .sexta, .sabado])
        #expect(depois(o.trocar(treino(1), com: treino(4))) == [.quarta: 4, .quinta: 2, .sexta: 3, .sabado: 1])
    }

    @Test func treinarEmUmDiaNovoNaoTiraOsOutrosDoLugar() {
        let o = organizacao([.quarta, .sabado])
        #expect(onde(o) == [.quarta: 1, .sabado: 2])
        #expect(o.semDia == [treino(3), treino(4)])
        #expect(depois(o.treinar(em: data(.sexta, em: o))) == [.quarta: 1, .sexta: 3, .sabado: 2])
        #expect(depois(o.treinar(em: data(.quinta, em: o), com: treino(4))) == [.quarta: 1, .quinta: 4, .sabado: 2])
    }

    /// O treino que estava em hoje, sem dia marcado, não foge quando a pessoa
    /// marca o primeiro dia.
    @Test func oPrimeiroDiaMarcadoMantemHoje() {
        let o = organizacao([])
        #expect(onde(o) == [.quarta: 1])
        let mudanca = o.treinar(em: data(.sexta, em: o), com: treino(3))
        #expect(mudanca.dias == [.quarta, .sexta])
        #expect(depois(mudanca) == [.quarta: 1, .sexta: 3])
    }

    @Test func marcarUmDiaQuePassouValeParaASemanaQueVem() {
        let o = organizacao([.quarta, .sabado])
        let mudanca = o.treinar(em: data(.segunda, em: o))
        #expect(mudanca.dias == [.segunda, .quarta, .sabado])
        #expect(mudanca.ordem == o.faltam)
    }

    @Test func descansarPassaOTreinoParaOProximoDia() {
        let o = organizacao([.quarta, .quinta, .sabado])
        #expect(depois(o.descansar(em: data(.quarta, em: o))) == [.quinta: 1, .sabado: 2])
    }

    @Test func comTreinoEmAndamentoODiaNovoRecebeOEscolhido() {
        let o = organizacao([.quarta, .sabado], emAndamento: 1)
        #expect(onde(o) == [.quarta: 1, .sabado: 2])
        let mudanca = o.treinar(em: data(.sexta, em: o), com: treino(4))
        #expect(depois(mudanca, emAndamento: 1) == [.quarta: 1, .sexta: 4, .sabado: 2])
    }

    @Test func osDiasVagosSaoOsLivresDeHojeEmDiante() {
        let o = organizacao([.quarta, .sabado])
        #expect(o.diasVagos.map(o.calendario.diaSemana) == [.quinta, .sexta])
    }

    @Test func avisaSoDoConflitoQueAMudancaCriou() {
        let o = organizacao([.quarta, .quinta, .sexta, .sabado])
        // Supino e desenvolvimento ficam seguidos.
        #expect(o.trocar(treino(2), com: treino(3)).conflitos == [.seguidos(treino(1), treino(3), [.ombros, .triceps])])
        let aceito = organizacao([.quarta, .quinta, .sexta, .sabado], ordem: [1, 3, 2, 4])
        #expect(aceito.trocar(treino(2), com: treino(4)).conflitos.isEmpty)
    }
}
