import Foundation

/// Tudo que a tela de Progresso mostra, calculado a partir das sessões
/// concluídas. Os registros só guardam `exercicioId`: o nome vem do plano atual
/// ou, para quem saiu dele, do que a sessão guardou (`SessaoTreino.nomes`).
struct ResumoProgresso: Equatable {
    static let sessoesRecentes = 10

    var totalTreinos: Int
    var volumeTotalKg: Double
    var semanas: [PontoSemanal]
    var recordes: [RecordeExercicio]
    /// Evolução da carga máxima por nome de exercício, em ordem cronológica.
    var evolucao: [String: [PontoEvolucao]]
    var recentes: [SessaoRecente]
    /// Exercícios com evolução que estão no plano atual.
    var exercicios: [String]
    /// Os que já saíram do plano, mas têm histórico.
    var exerciciosAntigos: [String]

    var temDados: Bool { totalTreinos > 0 }
}

extension ResumoProgresso {
    /// - Parameter quantidadeSemanas: quantas semanas (a atual e as anteriores)
    ///   os gráficos cobrem.
    init(
        plano: Plano,
        sessoes: [SessaoTreino],
        agora: Date = .now,
        calendar: Calendar = .current,
        quantidadeSemanas: Int = 8
    ) {
        let concluidas = sessoes
            .filter { $0.feitoEm != nil }
            .sorted { ($0.concluidaEm ?? .distantPast) < ($1.concluidaEm ?? .distantPast) }
        let nomes = Dictionary(
            plano.treinos.flatMap(\.exercicios).map { ($0.id, $0.nome) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
        let nomesDoPlano = Dictionary(nomes.values.map { ($0.chaveDeNome, $0) }, uniquingKeysWith: min)
        let focos = Dictionary(plano.treinos.map { ($0.diaIndex, $0.foco) }, uniquingKeysWith: { primeiro, _ in primeiro })

        func inicioSemana(_ data: Date) -> Date {
            calendar.dateInterval(of: .weekOfYear, for: data)?.start ?? calendar.startOfDay(for: data)
        }

        var porSemana: [Date: (volume: Double, treinos: Int)] = [:]
        var melhores: [String: RecordeExercicio] = [:]
        var evolucao: [String: [PontoEvolucao]] = [:]

        for sessao in concluidas {
            guard let fim = sessao.concluidaEm else { continue }
            let semana = inicioSemana(fim)
            let atual = porSemana[semana] ?? (0, 0)
            porSemana[semana] = (atual.volume + sessao.volumeTotalKg, atual.treinos + 1)

            var maximaNaSessao: [String: Double] = [:]
            for registro in sessao.registros where registro.cargaKg > 0 {
                let guardado = sessao.nomes?[registro.exercicioId]
                // Quem saiu e voltou ao plano tem outro id, mas é o mesmo exercício.
                guard let nome = nomes[registro.exercicioId]
                    ?? guardado.map({ nomesDoPlano[$0.chaveDeNome] ?? $0 }) else { continue }
                maximaNaSessao[nome] = max(maximaNaSessao[nome] ?? 0, registro.cargaKg)

                let candidato = RecordeExercicio(
                    exercicio: nome, cargaKg: registro.cargaKg, repeticoes: registro.repeticoes, data: registro.completedAt
                )
                if let melhor = melhores[nome],
                   (melhor.cargaKg, melhor.repeticoes) >= (candidato.cargaKg, candidato.repeticoes) {
                    continue
                }
                melhores[nome] = candidato
            }
            for (nome, carga) in maximaNaSessao {
                evolucao[nome, default: []].append(PontoEvolucao(data: fim, cargaMaximaKg: carga))
            }
        }

        let semanaAtual = inicioSemana(agora)
        let semanas = (0..<max(1, quantidadeSemanas)).reversed().compactMap { atras -> PontoSemanal? in
            guard let inicio = calendar.date(byAdding: .weekOfYear, value: -atras, to: semanaAtual) else { return nil }
            let totais = porSemana[inicio] ?? (0, 0)
            return PontoSemanal(inicioSemana: inicio, volumeKg: totais.volume, treinos: totais.treinos)
        }

        let recentes = concluidas.reversed().prefix(Self.sessoesRecentes).compactMap { sessao -> SessaoRecente? in
            guard let fim = sessao.concluidaEm else { return nil }
            return SessaoRecente(
                id: sessao.id, foco: sessao.foco ?? focos[sessao.diaIndex] ?? String(localized: "Treino"), concluidaEm: fim,
                duracao: sessao.duracao ?? 0, volumeKg: sessao.volumeTotalKg, series: sessao.registros.count
            )
        }

        let atuais = Set(nomes.values)
        let comEvolucao = evolucao.keys.sorted()
        self.init(
            totalTreinos: concluidas.count,
            volumeTotalKg: concluidas.reduce(0) { $0 + $1.volumeTotalKg },
            semanas: semanas,
            recordes: melhores.values.sorted { $0.exercicio < $1.exercicio },
            evolucao: evolucao,
            recentes: Array(recentes),
            exercicios: comEvolucao.filter(atuais.contains),
            exerciciosAntigos: comEvolucao.filter { !atuais.contains($0) }
        )
    }
}
