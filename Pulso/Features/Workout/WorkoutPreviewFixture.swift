import Foundation

/// Fixtures para Previews desta feature.
extension Treino {
    static var exemplo: Treino {
        Plano.exemplo.treinos[0]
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
}
