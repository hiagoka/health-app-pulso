import Foundation
import Testing
@testable import Pulso

struct AgendaSemanaTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        calendar.firstWeekday = 1
        return calendar
    }()
    /// Quarta-feira.
    private let quarta = Date(timeIntervalSince1970: 1_789_560_000)

    private func agora(_ dia: DiaSemana) -> Date { quarta.addingTimeInterval(Double(dia.rawValue - 4) * 86_400) }

    private static let nomes = [
        "Supino reto", "Agachamento livre", "Desenvolvimento com halteres", "Rosca direta", "Panturrilha em pé", "Prancha",
    ]

    private func plano(_ quantos: Int) -> Plano {
        var plano = Plano.exemplo
        plano.treinos = (1...quantos).map { dia in
            Treino(diaIndex: dia, foco: Self.nomes[dia - 1], exercicios: [
                Exercicio(
                    id: "\(dia)", ordem: 1, nome: Self.nomes[dia - 1], series: 3, repsAlvo: "10", cargaAlvoKg: 10,
                    descansoSegundos: nil, observacoes: nil
                ),
            ])
        }
        return plano
    }

    private func sessao(_ dia: Int, _ quando: DiaSemana, concluida: Bool = true) -> SessaoTreino {
        let data = agora(quando)
        let serie = RegistroSerie(
            id: UUID().uuidString, exercicioId: "\(dia)", numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: data
        )
        return SessaoTreino(
            id: UUID().uuidString, diaIndex: dia, iniciadaEm: data, concluidaEm: concluida ? data : nil, registros: [serie]
        )
    }

    private func agenda(
        _ quantos: Int = 4, hoje: DiaSemana = .quarta, _ sessoes: [SessaoTreino] = [], guardada: SemanaMontada? = nil
    ) -> AgendaSemana {
        let plano = plano(quantos), agora = agora(hoje)
        return AgendaSemana(
            plano: plano, semana: SemanaTreinos(plano: plano, sessoes: sessoes, agora: agora, calendar: calendar),
            sessoes: sessoes, guardada: guardada,
            repetidos: MusculosRepetidos.porDia(plano: plano, sessoes: sessoes, agora: agora, calendar: calendar),
            agora: agora, calendar: calendar
        )
    }

    private func onde(_ agenda: AgendaSemana) -> [DiaSemana: Int] {
        agenda.dias.reduce(into: [:]) { $0[agenda.diaSemana($1)] = agenda.treino(em: $1)?.diaIndex }
    }

    private func data(_ dia: DiaSemana, _ agenda: AgendaSemana) -> Date { agenda.dias[dia.rawValue - 1] }

    // MARK: Montar

    @Test func aSemanaJaVemProntaEComFolga() {
        #expect(onde(agenda(3, hoje: .domingo)) == [.segunda: 1, .quarta: 2, .sexta: 3])
        #expect(onde(agenda(4, hoje: .segunda)) == [.segunda: 1, .terca: 2, .quinta: 3, .sexta: 4])
        #expect(onde(agenda(2, hoje: .segunda)) == [.segunda: 1, .quinta: 2])
        #expect(onde(agenda(4)) == [.quarta: 1, .quinta: 2, .sexta: 3, .sabado: 4])
    }

    @Test func oQueNaoCabeFicaSemDia() {
        let a = agenda(4, hoje: .sexta)
        #expect(onde(a) == [.sexta: 1, .sabado: 2])
        #expect(a.semDia.map(\.diaIndex) == [3, 4])
    }

    @Test func osDiasNaoMudamSozinhosDepoisDeTreinar() {
        let segunda = agenda(4, hoje: .segunda)
        let terca = agenda(4, hoje: .terca, [sessao(1, .segunda)], guardada: segunda.montada)
        #expect(onde(terca) == [.terca: 2, .quinta: 3, .sexta: 4])
        #expect(terca.feitos(em: data(.segunda, terca)).map(\.diaIndex) == [1])
    }

    @Test func oTreinoPerdidoVaiParaOPrimeiroDiaLivre() {
        let segunda = agenda(4, hoje: .segunda)
        #expect(onde(agenda(4, hoje: .terca, guardada: segunda.montada)) == [.terca: 2, .quarta: 1, .quinta: 3, .sexta: 4])
    }

    @Test func outraSemanaOuOutroPlanoMontaDeNovo() {
        var montada = agenda(3, hoje: .segunda).montada
        montada.dias = [1: agora(.sabado)]
        montada.inicio = montada.inicio.addingTimeInterval(-7 * 86_400)
        #expect(onde(agenda(3, hoje: .segunda, guardada: montada)) == [.segunda: 1, .quarta: 2, .sexta: 3])
        montada = agenda(3, hoje: .segunda).montada
        montada.plano = .distantPast
        montada.dias = [1: agora(.sabado)]
        #expect(onde(agenda(3, hoje: .segunda, guardada: montada)) == [.segunda: 1, .quarta: 2, .sexta: 3])
    }

    @Test func oTreinoAbertoFicaEmHoje() {
        let a = agenda(4, [sessao(3, .quarta, concluida: false)])
        #expect(onde(a) == [.quarta: 3, .quinta: 2, .sexta: 1, .sabado: 4])
        #expect(a.proximo?.diaIndex == 3)
    }

    @Test func treinarNoDiaDeOutroNaoOcupaHojeDeNovo() {
        let a = agenda(3, [sessao(2, .quarta)])
        #expect(onde(a)[.quarta] == nil)
        #expect(a.faltam.map(\.diaIndex) == [1, 3])
    }

    // MARK: Mudar

    @Test func colocarTrocaOsDoisDeLugar() {
        let a = agenda()
        let mudanca = a.colocar(plano(4).treinos[3], em: data(.quarta, a))
        #expect(onde(agenda(guardada: mudanca.montada)) == [.quarta: 4, .quinta: 2, .sexta: 3, .sabado: 1])
        #expect(mudanca.semLugar == nil)
    }

    @Test func colocarEmUmDiaDeDescansoLevaODescansoParaOOutro() {
        let a = agenda(2, hoje: .segunda)
        let mudanca = a.colocar(plano(2).treinos[0], em: data(.terca, a))
        #expect(onde(agenda(2, hoje: .segunda, guardada: mudanca.montada)) == [.terca: 1, .quinta: 2])
    }

    @Test func descansarPassaOTreinoParaODiaLivre() {
        let a = agenda(3)
        #expect(onde(a) == [.quarta: 1, .quinta: 2, .sexta: 3])
        #expect(onde(agenda(3, guardada: a.descansar(em: data(.quarta, a)).montada)) == [.quinta: 2, .sexta: 3, .sabado: 1])
    }

    /// Sem dia livre, avisa, e o treino não volta sozinho para o descanso.
    @Test func descansarSemDiaLivreDeixaOTreinoForaDaSemana() {
        let a = agenda()
        let mudanca = a.descansar(em: data(.quarta, a))
        #expect(mudanca.semLugar?.diaIndex == 1)
        let depois = agenda(guardada: mudanca.montada)
        #expect(onde(depois) == [.quinta: 2, .sexta: 3, .sabado: 4])
        #expect(depois.semDia.map(\.diaIndex) == [1])
        let devolta = depois.colocar(plano(4).treinos[0], em: data(.quarta, depois))
        #expect(onde(agenda(guardada: devolta.montada)) == onde(a))
    }

    // MARK: Avisos

    @Test func avisaMusculoRepetidoEmDiasSeguidos() {
        let a = agenda()
        // Supino na quinta e desenvolvimento na sexta.
        let mudanca = a.colocar(plano(4).treinos[1], em: data(.quarta, a))
        #expect(mudanca.conflitos == [.seguidos(plano(4).treinos[0], plano(4).treinos[2], [.ombros, .triceps])])
        #expect(mudanca.avisoDisplay.hasPrefix(
            "Supino reto e Desenvolvimento com halteres ficam em dias seguidos, e os dois usam ombros e tríceps."
        ))
    }

    @Test func comDescansoNoMeioNaoAvisa() {
        let a = agenda(3, hoje: .segunda)
        #expect(a.colocar(plano(3).treinos[1], em: data(.segunda, a)).conflitos.isEmpty)
    }

    @Test func avisaOQueFoiTreinadoOntem() {
        let a = agenda(4, [sessao(1, .terca)])
        #expect(onde(a) == [.quarta: 2, .quinta: 3, .sexta: 4])
        #expect(a.colocar(plano(4).treinos[2], em: data(.quarta, a)).conflitos == [
            .recente(plano(4).treinos[2], MusculosRepetidos(musculos: [.ombros, .triceps], hoje: false)),
        ])
    }
}
