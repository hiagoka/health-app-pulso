/// O peso que a pessoa usou num exercício da última vez. Serve para um plano
/// novo não começar muito acima disso.
struct CargaUsada: Equatable, Sendable {
    var nome: String
    var cargaKg: Double
    var repeticoes: Int
}

extension [SessaoTreino] {
    /// Uma por exercício, da última vez em que ele foi feito, da mais recente
    /// para a mais antiga. Treinos sem concluir contam: o peso foi levantado.
    func cargasUsadas(plano: Plano?) -> [CargaUsada] {
        let nomes = Dictionary(
            (plano?.treinos ?? []).flatMap(\.exercicios).map { ($0.id, $0.nome) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
        var vistos: Set<String> = []
        var usadas: [CargaUsada] = []
        for sessao in sorted(by: { $0.iniciadaEm > $1.iniciadaEm }) {
            var porNome: [String: [RegistroSerie]] = [:]
            var ordem: [String] = []
            for registro in sessao.registros where registro.cargaKg > 0 && registro.repeticoes > 0 {
                guard let nome = sessao.nomes?[registro.exercicioId] ?? nomes[registro.exercicioId] else { continue }
                if porNome[nome] == nil { ordem.append(nome) }
                porNome[nome, default: []].append(registro)
            }
            for nome in ordem where vistos.insert(nome.chaveDeNome).inserted {
                if let usada = CargaUsada(nome: nome, series: porNome[nome] ?? []) { usadas.append(usada) }
            }
        }
        return usadas
    }
}

private extension CargaUsada {
    /// A carga da maioria das séries, para uma só fora do comum não decidir. No
    /// empate, a mais leve.
    init?(nome: String, series: [RegistroSerie]) {
        let porCarga = Dictionary(grouping: series, by: \.cargaKg)
        guard let (carga, iguais) = porCarga.max(by: { ($0.value.count, -$0.key) < ($1.value.count, -$1.key) }),
              let repeticoes = iguais.map(\.repeticoes).min()
        else { return nil }
        self.init(nome: nome, cargaKg: carga, repeticoes: repeticoes)
    }
}
