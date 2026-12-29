import Foundation
import Testing
@testable import Pulso

struct ResumoProgressoTests {
    /// Segunda-feira, 5 de outubro de 2026, calendário gregoriano fixo (semana começa na segunda).
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    private func data(_ dia: Int, mes: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: mes, day: dia, hour: 10)) ?? .distantPast
    }

    /// Início (segunda, 00:00) da semana que começa no dia dado.
    private func semana(_ dia: Int, mes: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: mes, day: dia)) ?? .distantPast
    }

    private func registro(_ n: Int, ex: String = "1", carga: Double, reps: Int, em: Date) -> RegistroSerie {
        RegistroSerie(id: "\(ex)-\(n)-\(em.timeIntervalSince1970)", exercicioId: ex, numero: n, cargaKg: carga, repeticoes: reps, rpe: nil, completedAt: em)
    }

    private func sessao(_ id: String, dia: Int = 1, fim: Date?, _ registros: [RegistroSerie]) -> SessaoTreino {
        SessaoTreino(id: id, diaIndex: dia, iniciadaEm: (fim ?? .now).addingTimeInterval(-1800), concluidaEm: fim, registros: registros)
    }

    private func resumo(_ sessoes: [SessaoTreino], semanas: Int = 4) -> ResumoProgresso {
        ResumoProgresso(plano: .exemplo, sessoes: sessoes, agora: data(14), calendar: calendar, quantidadeSemanas: semanas)
    }

    @Test func semSessoesNaoTemDadosMasTemSemanasZeradas() {
        let r = resumo([])
        #expect(r.temDados == false)
        #expect(r.totalTreinos == 0)
        #expect(r.semanas.count == 4)
        #expect(r.semanas.allSatisfy { $0.volumeKg == 0 && $0.treinos == 0 })
        #expect(r.recordes.isEmpty)
        #expect(r.recentes.isEmpty)
    }

    @Test func sessaoNaoConcluidaNaoConta() {
        #expect(resumo([sessao("a", fim: nil, [registro(1, carga: 40, reps: 10, em: data(13))])]).totalTreinos == 0)
    }

    @Test func semanasSaoContiguasOrdenadasEAtualEhAUltima() {
        let r = resumo([], semanas: 3)
        #expect(r.semanas.map(\.inicioSemana) == [semana(28, mes: 9), semana(5), semana(12)])
    }

    @Test func volumeETreinosSaoAgrupadosPorSemana() {
        let r = resumo([
            sessao("a", fim: data(7), [registro(1, carga: 40, reps: 10, em: data(7))]),  // semana de 5/10: 400
            sessao("b", fim: data(9), [registro(1, carga: 50, reps: 10, em: data(9))]),  // 500
            sessao("c", fim: data(14), [registro(1, carga: 20, reps: 5, em: data(14))]), // semana de 12/10: 100
        ])
        let porInicio = Dictionary(uniqueKeysWithValues: r.semanas.map { ($0.inicioSemana, $0) })
        #expect(porInicio[semana(5)]?.volumeKg == 900)
        #expect(porInicio[semana(5)]?.treinos == 2)
        #expect(porInicio[semana(12)]?.volumeKg == 100)
        #expect(r.totalTreinos == 3)
        #expect(r.volumeTotalKg == 1000)
    }

    @Test func sessaoForaDaJanelaContaNoTotalMasNaoNosGraficos() {
        let r = resumo([sessao("velha", fim: data(1, mes: 7), [registro(1, carga: 40, reps: 10, em: data(1, mes: 7))])])
        #expect(r.totalTreinos == 1)
        #expect(r.semanas.allSatisfy { $0.treinos == 0 })
    }

    @Test func recordeEhAMaiorCargaEEmEmpateAsMaisRepeticoes() {
        let r = resumo([
            sessao("a", fim: data(7), [registro(1, carga: 40, reps: 10, em: data(7))]),
            sessao("b", fim: data(14), [
                registro(1, carga: 50, reps: 6, em: data(14)),
                registro(2, carga: 50, reps: 8, em: data(14)),
                registro(3, carga: 45, reps: 12, em: data(14)),
            ]),
        ])
        let supino = r.recordes.first { $0.exercicio == "Supino reto" }
        #expect(supino?.cargaKg == 50)
        #expect(supino?.repeticoes == 8)
        #expect(supino?.data == data(14))
    }

    @Test func exercicioSemCargaOuForaDoPlanoNaoViraRecorde() {
        let r = resumo([sessao("a", fim: data(7), [
            registro(1, ex: "1", carga: 0, reps: 30, em: data(7)),
            registro(1, ex: "desconhecido", carga: 80, reps: 5, em: data(7)),
        ])])
        #expect(r.recordes.isEmpty)
        #expect(r.evolucao.isEmpty)
    }

    @Test func evolucaoTemUmPontoPorSessaoComACargaMaximaEmOrdemCronologica() {
        let r = resumo([
            sessao("b", fim: data(14), [registro(1, carga: 50, reps: 8, em: data(14)), registro(2, carga: 47.5, reps: 8, em: data(14))]),
            sessao("a", fim: data(7), [registro(1, carga: 40, reps: 10, em: data(7))]),
        ])
        #expect(r.evolucao["Supino reto"] == [
            PontoEvolucao(data: data(7), cargaMaximaKg: 40),
            PontoEvolucao(data: data(14), cargaMaximaKg: 50),
        ])
        #expect(r.exercicios == ["Supino reto"])
    }

    @Test func recentesVemDoMaisNovoParaOMaisAntigoComFocoDoPlano() {
        let r = resumo([
            sessao("a", dia: 1, fim: data(7), [registro(1, carga: 40, reps: 10, em: data(7))]),
            sessao("b", dia: 2, fim: data(9), [registro(1, ex: "3", carga: 45, reps: 10, em: data(9))]),
        ])
        #expect(r.recentes.map(\.id) == ["b", "a"])
        #expect(r.recentes.map(\.foco) == ["Costas e bíceps", "Peito e tríceps"])
        #expect(r.recentes[0].series == 1)
        #expect(r.recentes[0].duracao == 1800)
    }

    @Test func recentesSaoLimitadosAoMaximo() {
        let muitas = (1...14).map { i in
            sessao("s\(i)", fim: data(1).addingTimeInterval(Double(i) * 3600), [registro(1, carga: 40, reps: 10, em: data(1))])
        }
        let r = resumo(muitas)
        #expect(r.recentes.count == ResumoProgresso.sessoesRecentes)
        #expect(r.recentes.first?.id == "s14")
        #expect(r.totalTreinos == 14)
    }

    @Test func exercicioQueSaiuDoPlanoContinuaNosRecordesPeloNomeGuardado() {
        var antiga = sessao("a", dia: 1, fim: data(7), [registro(1, ex: "antigo", carga: 80, reps: 5, em: data(7))])
        antiga.nomes = ["antigo": "Barra fixa"]
        antiga.foco = "Pernas e glúteos"
        let r = resumo([antiga, sessao("b", fim: data(14), [registro(1, carga: 40, reps: 10, em: data(14))])])
        #expect(r.recordes.map(\.exercicio) == ["Barra fixa", "Supino reto"])
        #expect(r.exercicios == ["Supino reto"])
        #expect(r.exerciciosAntigos == ["Barra fixa"])
        // O dia 1 do plano atual é outro treino.
        #expect(r.recentes.last?.foco == "Pernas e glúteos")
    }

    @Test func exercicioQueVoltouComOutroIdFicaNaMesmaEvolucao() {
        var antiga = sessao("a", fim: data(7), [registro(1, ex: "antigo", carga: 35, reps: 10, em: data(7))])
        antiga.nomes = ["antigo": "supino Reto "]
        let r = resumo([antiga, sessao("b", fim: data(14), [registro(1, carga: 40, reps: 10, em: data(14))])])
        #expect(r.evolucao["Supino reto"]?.map(\.cargaMaximaKg) == [35, 40])
        #expect(r.exerciciosAntigos.isEmpty)
    }
}
