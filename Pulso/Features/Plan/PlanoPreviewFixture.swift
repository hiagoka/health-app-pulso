import Foundation

/// Plano de exemplo para Previews.
extension Plano {
    static var exemplo: Plano {
        Plano(
            versao: 1,
            status: .ativo,
            geradoEm: ISO8601DateParser.parse("2026-09-01T09:00:00Z") ?? .now,
            objetivo: .ganhoMassa,
            nivel: .intermediario,
            diasPorSemana: 3,
            treinos: [
                Treino(diaIndex: 1, foco: "Peito e tríceps", exercicios: [
                    Exercicio(id: "1", ordem: 1, nome: "Supino reto", series: 4, repsAlvo: "8-10", cargaAlvoKg: 40, descansoSegundos: 90, observacoes: nil),
                    Exercicio(id: "2", ordem: 2, nome: "Tríceps corda", series: 3, repsAlvo: "10-12", cargaAlvoKg: 15, descansoSegundos: 60, observacoes: nil),
                ]),
                Treino(diaIndex: 2, foco: "Costas e bíceps", exercicios: [
                    Exercicio(id: "3", ordem: 1, nome: "Puxada frontal", series: 4, repsAlvo: "8-10", cargaAlvoKg: 45, descansoSegundos: 90, observacoes: nil),
                ]),
                Treino(diaIndex: 3, foco: "Pernas", exercicios: [
                    Exercicio(id: "4", ordem: 1, nome: "Agachamento", series: 4, repsAlvo: "6-8", cargaAlvoKg: 60, descansoSegundos: 120, observacoes: "Aquecer bem antes"),
                ]),
            ]
        )
    }
}

/// Semana de exemplo para Previews: o primeiro dia feito.
extension SemanaTreinos {
    static var exemplo: SemanaTreinos { SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2) }
}

extension CalendarioSemana {
    static func exemplo(_ semana: SemanaTreinos = .exemplo, dias: Set<DiaSemana> = [.segunda, .quarta, .sexta]) -> CalendarioSemana {
        CalendarioSemana(plano: .exemplo, semana: semana, sessoes: [], diasDeTreino: dias)
    }
}

extension OrganizacaoSemana {
    static var exemplo: OrganizacaoSemana { OrganizacaoSemana(plano: .exemplo, semana: .exemplo, calendario: .exemplo()) }
}
