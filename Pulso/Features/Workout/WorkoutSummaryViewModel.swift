import Observation

/// Compara o treino concluído com o histórico para montar o resumo.
@MainActor
@Observable
final class WorkoutSummaryViewModel {
    /// Bem acima do que um usuário acumula em meses de treino.
    private static let sessoesConsideradas = 500

    let treino: Treino
    let sessao: SessaoTreino
    private(set) var resultado: ResultadoTreino?

    private let repository: any WorkoutSessionRepository

    init(treino: Treino, sessao: SessaoTreino, repository: any WorkoutSessionRepository) {
        self.treino = treino
        self.sessao = sessao
        self.repository = repository
    }

    /// Exercícios com ao menos uma série, na ordem do treino.
    var feitos: [Exercicio] {
        treino.exercicios
            .sorted { $0.ordem < $1.ordem }
            .filter { !sessao.registros(para: $0.id).isEmpty }
    }

    /// O recorde de maior carga, para o destaque.
    var recordePrincipal: (nome: String, cargaKg: Double)? {
        feitos
            .filter { resultado?.recordes.contains($0.id) == true }
            .compactMap { exercicio in
                sessao.registros(para: exercicio.id).map(\.cargaKg).max().map { (exercicio.nome, $0) }
            }
            .max { $0.1 < $1.1 }
    }

    /// Sem o histórico, o resumo aparece do mesmo jeito, só sem comparações.
    func carregar() async {
        let historico = (try? await repository.recentSessions(limit: Self.sessoesConsideradas)) ?? []
        resultado = ResultadoTreino(treino: treino, sessao: sessao, historico: historico)
    }
}
