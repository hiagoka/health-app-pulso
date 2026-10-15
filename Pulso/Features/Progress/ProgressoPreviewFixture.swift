import Foundation

/// Histórico de exemplo para Previews: duas sessões por semana nas últimas
/// seis semanas, com a carga do supino subindo aos poucos.
extension SessaoTreino {
    static func exemploHistorico(plano: Plano = .exemplo, agora: Date = .now) -> [SessaoTreino] {
        let supino = plano.treinos[0].exercicios[0]
        let puxada = plano.treinos[1].exercicios[0]
        return (0..<12).map { i in
            let semanasAtras = 5 - i / 2
            let fim = agora.addingTimeInterval(-Double(semanasAtras) * 7 * 86_400 - Double(i % 2) * 2 * 86_400)
            let (treino, exercicio) = i % 2 == 0 ? (plano.treinos[0], supino) : (plano.treinos[1], puxada)
            let carga = exercicio.cargaAlvoKg + Double(i) * 1.25
            return SessaoTreino(
                id: "exemplo-\(i)", diaIndex: treino.diaIndex,
                iniciadaEm: fim.addingTimeInterval(-3_000), concluidaEm: fim,
                registros: (1...exercicio.series).map { n in
                    RegistroSerie(
                        id: "exemplo-\(i)-\(n)", exercicioId: exercicio.id, numero: n,
                        cargaKg: carga, repeticoes: 10 - n / 2, rpe: 6 + n / 2, completedAt: fim
                    )
                }
            )
        }
    }
}
