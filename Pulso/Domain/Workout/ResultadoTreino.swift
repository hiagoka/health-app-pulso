import Foundation

/// O que um treino concluído representou: quanto foi feito e o que melhorou
/// em relação aos treinos anteriores.
struct ResultadoTreino: Equatable {
    var minutos: Int
    var volumeKg: Double
    var seriesFeitas: Int
    var seriesPlanejadas: Int
    /// Média do esforço anotado, ou `nil` se nenhuma série tem.
    var esforcoMedio: Double?
    /// Quanto o volume passou do último treino igual a este, ou `nil` se não
    /// passou ou não há com o que comparar.
    var volumeAMaisKg: Double?
    /// Ids dos exercícios com a maior carga já registrada.
    var recordes: Set<String>
    /// O quanto cada exercício pesou perto do maior do treino, de 0 a 1, na
    /// ordem em que foram feitos.
    var intensidades: [Double]

    var completo: Bool { seriesFeitas >= seriesPlanejadas }
    var fracaoFeita: Double {
        seriesPlanejadas > 0 ? min(1, Double(seriesFeitas) / Double(seriesPlanejadas)) : 0
    }
}

extension ResultadoTreino {
    /// - Parameter historico: sessões concluídas, em qualquer ordem. Pode
    ///   incluir a própria `sessao`, que é ignorada.
    init(treino: Treino, sessao: SessaoTreino, historico: [SessaoTreino]) {
        let anteriores = historico
            .filter { $0.id != sessao.id && $0.iniciadaEm < sessao.iniciadaEm && $0.feitoEm != nil }
            .sorted { $0.iniciadaEm > $1.iniciadaEm }
            .map { $0.usandoIds(de: treino) }

        // Só compara com um treino dos mesmos exercícios: com outros, mais ou
        // menos quilos não diz nada.
        let exercicios = Set(sessao.registros.map(\.exercicioId))
        let ultimo = anteriores.first { Set($0.registros.map(\.exercicioId)) == exercicios }
        let diferenca = ultimo.map { sessao.volumeTotalKg - $0.volumeTotalKg }

        let maximasAnteriores = Self.cargasMaximas(anteriores.flatMap(\.registros))
        let recordes = Self.cargasMaximas(sessao.registros).filter { id, carga in
            // A primeira vez de um exercício não é recorde.
            maximasAnteriores[id].map { carga > $0 } ?? false
        }

        self.init(
            minutos: max(1, Int(((sessao.duracao ?? 0) / 60).rounded())),
            volumeKg: sessao.volumeTotalKg,
            seriesFeitas: sessao.registros.count,
            seriesPlanejadas: treino.totalSeries,
            esforcoMedio: sessao.rpeMedio,
            volumeAMaisKg: diferenca.flatMap { $0 > 0 ? $0 : nil },
            recordes: Set(recordes.keys),
            intensidades: Self.intensidades(sessao.registros)
        )
    }

    /// Média das séries de cada exercício, em carga vezes repetições. Só com o
    /// peso do corpo, valem as repetições.
    private static func intensidades(_ registros: [RegistroSerie]) -> [Double] {
        let comCarga = registros.contains { $0.cargaKg > 0 }
        var ordem: [String] = []
        var series: [String: [Double]] = [:]
        for registro in registros.sorted(by: { $0.completedAt < $1.completedAt }) {
            if series[registro.exercicioId] == nil { ordem.append(registro.exercicioId) }
            series[registro.exercicioId, default: []]
                .append(Double(registro.repeticoes) * (comCarga ? registro.cargaKg : 1))
        }
        let medias = ordem.compactMap { series[$0] }.map { $0.reduce(0, +) / Double($0.count) }
        guard let maior = medias.max(), maior > 0 else { return medias.map { _ in 1 } }
        return medias.map { $0 / maior }
    }

    /// Maior carga por exercício, sem os feitos só com o peso do corpo.
    private static func cargasMaximas(_ registros: [RegistroSerie]) -> [String: Double] {
        Dictionary(registros.filter { $0.cargaKg > 0 }.map { ($0.exercicioId, $0.cargaKg) }, uniquingKeysWith: max)
    }
}

private extension SessaoTreino {
    /// Um exercício que saiu do plano e voltou tem outro id: pelo nome guardado,
    /// as séries antigas passam a apontar para ele.
    func usandoIds(de treino: Treino) -> SessaoTreino {
        guard let nomes else { return self }
        let ids = Dictionary(treino.exercicios.map { ($0.nome.chaveDeNome, $0.id) }, uniquingKeysWith: { primeiro, _ in primeiro })
        let atuais = Set(treino.exercicios.map(\.id))
        var copia = self
        copia.registros = registros.map { registro in
            guard !atuais.contains(registro.exercicioId),
                  let nome = nomes[registro.exercicioId], let id = ids[nome.chaveDeNome] else { return registro }
            var registro = registro
            registro.exercicioId = id
            return registro
        }
        return copia
    }
}
