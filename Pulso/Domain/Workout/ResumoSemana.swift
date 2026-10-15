import Foundation

/// Resumo dos treinos feitos desde que o plano atual foi gerado (ou ajustado),
/// enviado à IA no ajuste semanal. É calculado no app a partir do SwiftData,
/// porque o servidor não tem o histórico de séries.
struct ResumoSemana: Equatable {
    var treinosConcluidos: Int
    var treinosPlanejados: Int
    var dias: [ResumoDia]

    /// `true` quando há ao menos um treino concluído para a IA analisar.
    var temDados: Bool { treinosConcluidos > 0 }
}

extension ResumoSemana {
    /// Só entram sessões concluídas depois de `plano.geradoEm`: um ajuste
    /// anterior já "consumiu" o que veio antes dele. Se um dia teve mais de
    /// uma sessão no período, vale a mais recente.
    init(plano: Plano, sessoes: [SessaoTreino]) {
        let maisRecentePorDia = Dictionary(
            sessoes.compactMap { sessao -> (Int, SessaoTreino)? in
                guard let fim = sessao.concluidaEm, fim >= plano.geradoEm else { return nil }
                return (sessao.diaIndex, sessao)
            },
            uniquingKeysWith: { atual, nova in
                (nova.concluidaEm ?? .distantPast) > (atual.concluidaEm ?? .distantPast) ? nova : atual
            }
        )

        let dias = plano.treinos
            .sorted { $0.diaIndex < $1.diaIndex }
            .map { treino in
                ResumoDia(
                    diaIndex: treino.diaIndex,
                    concluido: maisRecentePorDia[treino.diaIndex] != nil,
                    exercicios: maisRecentePorDia[treino.diaIndex].map { sessao in
                        treino.exercicios.map { ResumoExercicio(exercicio: $0, sessao: sessao) }
                    } ?? []
                )
            }

        self.init(
            treinosConcluidos: dias.filter(\.concluido).count,
            treinosPlanejados: plano.treinos.count,
            dias: dias
        )
    }
}

private extension ResumoExercicio {
    init(exercicio: Exercicio, sessao: SessaoTreino) {
        let registros = sessao.registros(para: exercicio.id)
        let rpes = registros.compactMap(\.rpe)
        self.init(
            nome: exercicio.nome,
            seriesPlanejadas: exercicio.series,
            seriesFeitas: registros.count,
            cargaMediaKg: Self.media(registros.map(\.cargaKg)),
            repeticoesMedias: Self.media(registros.map { Double($0.repeticoes) }),
            rpeMedio: Self.media(rpes.map(Double.init))
        )
    }

    static func media(_ valores: [Double]) -> Double? {
        valores.isEmpty ? nil : valores.reduce(0, +) / Double(valores.count)
    }
}
