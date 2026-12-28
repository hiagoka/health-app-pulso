import Foundation

/// Fixtures para Previews desta feature.
extension Treino {
    static var exemplo: Treino {
        Plano.exemplo.treinos[0]
    }

    static var exemploPesoDoCorpo: Treino {
        Treino(diaIndex: 1, foco: "Corpo inteiro", exercicios: [
            Exercicio(id: "pc1", ordem: 1, nome: "Prancha", series: 3, repsAlvo: "30-45s", cargaAlvoKg: 0, descansoSegundos: 45, observacoes: nil),
            Exercicio(id: "pc2", ordem: 2, nome: "Flexão de braço com apoio elevado", series: 3, repsAlvo: "8-12", cargaAlvoKg: 0, descansoSegundos: 60, observacoes: nil),
            Exercicio(id: "pc3", ordem: 3, nome: "Agachamento goblet", series: 3, repsAlvo: "10-12", cargaAlvoKg: 12.5, descansoSegundos: 60, observacoes: nil),
        ])
    }
}

extension SessaoTreino {
    static var exemploEmAndamento: SessaoTreino {
        let exercicio = Treino.exemplo.exercicios[0]
        return SessaoTreino(
            id: "sessao-exemplo",
            diaIndex: Treino.exemplo.diaIndex,
            iniciadaEm: Date().addingTimeInterval(-32 * 60),
            concluidaEm: nil,
            registros: [
                RegistroSerie(
                    id: "1", exercicioId: exercicio.id, numero: 1,
                    cargaKg: 40, repeticoes: 10, rpe: 7, completedAt: .now
                ),
            ]
        )
    }

    /// Todas as séries do treino de exemplo registradas, falta concluir.
    static var exemploTudoFeito: SessaoTreino {
        var sessao = exemploEmAndamento
        sessao.registros = Treino.exemplo.exercicios.flatMap { exercicio in
            exercicio.seriesPlanejadas.map { serie in
                RegistroSerie(
                    id: "\(exercicio.id)-\(serie.numero)", exercicioId: exercicio.id, numero: serie.numero,
                    cargaKg: serie.cargaAlvoKg + (serie.numero > 2 ? 2.5 : 0), repeticoes: 10,
                    rpe: 6 + serie.numero, completedAt: .now
                )
            }
        }
        return sessao
    }

    static var exemploConcluida: SessaoTreino {
        var sessao = exemploTudoFeito
        sessao.concluidaEm = .now
        return sessao
    }

    /// O mesmo treino uma semana antes, só com a carga do plano.
    static var exemploAnterior: SessaoTreino {
        var sessao = exemploTudoFeito
        sessao.id = "sessao-anterior"
        sessao.iniciadaEm.addTimeInterval(-7 * 24 * 60 * 60)
        sessao.concluidaEm = sessao.iniciadaEm.addingTimeInterval(35 * 60)
        for indice in sessao.registros.indices where sessao.registros[indice].exercicioId == Treino.exemplo.exercicios[0].id {
            sessao.registros[indice].cargaKg = 40
        }
        return sessao
    }

    static var exemploConcluidaPesoDoCorpo: SessaoTreino {
        SessaoTreino(
            id: "sessao-peso-do-corpo",
            diaIndex: Treino.exemploPesoDoCorpo.diaIndex,
            iniciadaEm: Date().addingTimeInterval(-18 * 60),
            concluidaEm: .now,
            registros: [
                RegistroSerie(id: "1", exercicioId: "pc1", numero: 1, cargaKg: 0, repeticoes: 40, rpe: nil, completedAt: .now),
                RegistroSerie(id: "2", exercicioId: "pc2", numero: 1, cargaKg: 0, repeticoes: 12, rpe: nil, completedAt: .now),
            ]
        )
    }
}
