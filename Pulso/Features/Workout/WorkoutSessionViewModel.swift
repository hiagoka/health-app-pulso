import Foundation
import Observation

enum ExercicioExecucaoStatus {
    case concluido
    case atual
    case pendente
}

@MainActor
@Observable
final class WorkoutSessionViewModel {
    enum Estado: Equatable {
        case carregando
        case pronto
        case erro(String)
    }

    private(set) var treino: Treino
    private(set) var estado: Estado = .carregando
    private(set) var sessao: SessaoTreino?
    /// Quando o descanso atual termina, ou `nil` se não há descanso rodando.
    /// A View lê isso via `TimelineView` para contar regressivamente sem
    /// nenhum Timer/Task manual.
    private(set) var restEndsAt: Date?
    private var serieRecenteId: String?

    private let repository: any WorkoutSessionRepository
    /// Entregue pela View, que só conhece o container depois do `init`.
    var restNotifier: (any RestNotifier)?

    init(treino: Treino, repository: any WorkoutSessionRepository) {
        self.treino = treino
        self.repository = repository
    }

    /// Depois de trocar um exercício o plano mudou: adota o treino deste dia
    /// da versão nova. As séries já registradas dos outros exercícios seguem
    /// valendo, porque a troca não mexe nos ids deles.
    func aplicarPlano(_ plano: Plano) {
        if let atualizado = plano.semPausados.treinos.first(where: { $0.diaIndex == treino.diaIndex }) {
            treino = atualizado
            // A próxima série pode ser do exercício trocado.
            agendarAviso()
        }
    }

    func carregar() async {
        estado = .carregando
        do {
            if let existente = try await repository.activeSession(diaIndex: treino.diaIndex) {
                sessao = existente
            } else {
                sessao = try await repository.start(diaIndex: treino.diaIndex)
            }
            estado = .pronto
        } catch {
            estado = .erro(String(localized: "Não foi possível abrir o treino. Tente de novo."))
        }
    }

    var exercicios: [Exercicio] {
        treino.exercicios.sorted { $0.ordem < $1.ordem }
    }

    func registros(for exercicio: Exercicio) -> [RegistroSerie] {
        (sessao?.registros(para: exercicio.id) ?? []).sorted { $0.numero < $1.numero }
    }

    private func registrosCount(for exercicio: Exercicio) -> Int {
        registros(for: exercicio).count
    }

    var exercicioAtual: Exercicio? {
        exercicios.first { registrosCount(for: $0) < $0.series }
    }

    func status(for exercicio: Exercicio) -> ExercicioExecucaoStatus {
        if registrosCount(for: exercicio) >= exercicio.series { return .concluido }
        if exercicio.id == exercicioAtual?.id { return .atual }
        return .pendente
    }

    var totalSeries: Int {
        exercicios.reduce(0) { $0 + $1.series }
    }

    var seriesFeitas: Int {
        sessao?.registros.count ?? 0
    }

    var treinoConcluido: Bool {
        sessao != nil && exercicioAtual == nil
    }

    /// Segundos restantes de descanso, ou `nil` se não há descanso rodando
    /// ou se já terminou.
    func restRemaining(at now: Date = .now) -> Int? {
        guard let restEndsAt else { return nil }
        let remaining = Int(restEndsAt.timeIntervalSince(now).rounded(.up))
        return remaining > 0 ? remaining : nil
    }

    func restTotal(for exercicio: Exercicio) -> Int {
        exercicio.descansoSegundos ?? 60
    }

    /// Tempo total de treino até agora, sessão em andamento ou concluída.
    func elapsed(at now: Date = .now) -> TimeInterval {
        guard let sessao else { return 0 }
        return (sessao.concluidaEm ?? now).timeIntervalSince(sessao.iniciadaEm)
    }

    /// A pessoa não quer mais esperar.
    func pularDescanso() {
        restEndsAt = nil
        restNotifier?.cancelar()
    }

    /// O tempo acabou sozinho. Não cancela o aviso: com a tela recém bloqueada
    /// o app ainda roda alguns segundos e apagaria o que acabou de aparecer.
    func terminarDescanso() {
        restEndsAt = nil
    }

    /// Saiu da tela no meio do descanso.
    func sair() {
        restNotifier?.cancelar()
    }

    private func agendarAviso() {
        guard let restEndsAt, let proximo = exercicioAtual else {
            restNotifier?.cancelar()
            return
        }
        restNotifier?.agendar(
            terminaEm: restEndsAt,
            mensagem: WorkoutVoice.fimDoDescanso(
                exercicio: proximo.nome, numero: registrosCount(for: proximo) + 1
            )
        )
    }

    /// A série que acabou de ser registrada nesta abertura da tela, para
    /// perguntar como foi.
    var serieRecente: RegistroSerie? {
        sessao?.registros.first { $0.id == serieRecenteId }
    }

    /// Anota o esforço da série recente; repetir o mesmo valor limpa. Se não
    /// der pra salvar, a escolha só não aparece: é um dado opcional e não vale
    /// interromper o treino com uma tela de erro.
    func anotarEsforco(_ rpe: Int) async {
        guard let sessaoAtual = sessao, var serie = serieRecente else { return }
        serie.rpe = serie.rpe == rpe ? nil : rpe
        guard (try? await repository.logSerie(serie, in: sessaoAtual.id)) != nil else { return }
        // Só o esforço: a sessão pode ter ganhado outra série enquanto salvava.
        if let indice = sessao?.registros.firstIndex(where: { $0.id == serie.id }) {
            sessao?.registros[indice].rpe = serie.rpe
        }
    }

    func logSerie(exercicio: Exercicio, numero: Int, cargaKg: Double, repeticoes: Int, rpe: Int? = nil) async {
        guard let sessaoAtual = sessao else { return }
        let registro = RegistroSerie(
            id: UUID().uuidString, exercicioId: exercicio.id, numero: numero,
            cargaKg: cargaKg, repeticoes: repeticoes, rpe: rpe, completedAt: .now
        )
        do {
            sessao = try await repository.logSerie(registro, in: sessaoAtual.id)
            serieRecenteId = registro.id
            // Depois da última série não há o que esperar.
            restEndsAt = treinoConcluido ? nil : Date().addingTimeInterval(TimeInterval(restTotal(for: exercicio)))
            agendarAviso()
        } catch {
            estado = .erro(String(localized: "Não foi possível salvar a série. Tente de novo."))
        }
    }

    func concluirTreino() async -> SessaoTreino? {
        guard let sessaoAtual = sessao else { return nil }
        do {
            let concluida = try await repository.completeSession(sessaoAtual.id)
            sessao = concluida
            restNotifier?.cancelar()
            return concluida
        } catch {
            estado = .erro(String(localized: "Não foi possível concluir o treino. Tente de novo."))
            return nil
        }
    }
}
