import Foundation
import Observation

/// Ajuste semanal do plano (premium): pede uma proposta à IA a partir dos
/// treinos feitos e só grava quando o usuário aceita. Um comentário é
/// opcional e gera outra proposta.
@MainActor
@Observable
final class PlanAdjustmentViewModel {
    enum Estado: Equatable {
        case fechado
        /// Com quantos treinos a IA está trabalhando.
        case ajustando(treinos: Int)
        /// O que mudaria. Ainda não está gravado.
        case proposta(Plano, [MudancaExercicio])
        /// A IA olhou e manteve tudo.
        case semMudancas
        /// Sem treino nem comentário não há o que analisar.
        case semTreinos
        /// Gravado; `anterior` é o plano que o desfazer devolve.
        case aplicado(ajustes: Int, novo: Plano, anterior: Plano)
        case erro(String)
    }

    /// Mesmo limite do schema do `adjust-plan` (`FEEDBACK_MAX_LENGTH`).
    static let limiteFeedback = 500
    /// Quantas sessões recentes buscar: bem mais que uma semana de treinos.
    private static let sessoesConsideradas = 50

    var feedback = ""
    private(set) var estado: Estado = .fechado
    /// O último comentário falava de dor: a tela não pode dizer que está tudo bem.
    private(set) var dorRelatada = false
    private(set) var falhouAoVoltar = false

    /// O plano de que a proposta partiu.
    private var base: Plano?
    /// Muda a cada pedido ou cancelamento: resposta de um pedido velho não conta.
    private var pedido = 0
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository

    init(planRepository: any PlanRepository, workoutRepository: any WorkoutSessionRepository) {
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
    }

    /// `plano` é sempre o atual, e não a proposta anterior: senão, um
    /// comentário somaria o mesmo ajuste duas vezes.
    func ajustar(_ plano: Plano) async {
        if case .ajustando = estado { return }
        pedido += 1
        let meu = pedido
        base = plano
        dorRelatada = false
        let texto = String(feedback.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limiteFeedback))
        let resultado = await proposta(plano, texto: texto, pedido: meu)
        if pedido == meu { estado = resultado }
    }

    private func proposta(_ plano: Plano, texto: String, pedido meu: Int) async -> Estado {
        do {
            let sessoes = try await workoutRepository.recentSessions(limit: Self.sessoesConsideradas)
            guard pedido == meu else { return .fechado }
            let resumo = ResumoSemana(plano: plano, sessoes: sessoes)
            guard resumo.temDados || !texto.isEmpty else { return .semTreinos }

            estado = .ajustando(treinos: resumo.treinosConcluidos)
            let resultado = try await planRepository.adjust(
                plano, resumo: resumo, feedback: texto.isEmpty ? nil : texto
            )
            guard pedido == meu else { return .fechado }
            dorRelatada = resultado.dor
            guard resultado.ajustado else {
                return .erro(resultado.dor ? Self.mensagemSemAjusteComDor : Self.mensagemSemAjuste)
            }
            let mudancas = resultado.plano.mudancas(desde: plano)
            return mudancas.isEmpty ? .semMudancas : .proposta(resultado.plano, mudancas)
        } catch let erro as LocalizedError {
            return .erro(erro.errorDescription ?? Self.mensagemGenerica)
        } catch {
            return .erro(Self.mensagemGenerica)
        }
    }

    /// Grava a proposta que está no cartão. Devolve o plano que passou a valer.
    func aceitar() async -> Plano? {
        guard case .proposta(let novo, let mudancas) = estado, let base else { return nil }
        guard await gravar(novo) else { return nil }
        feedback = ""
        estado = .aplicado(ajustes: mudancas.count, novo: novo, anterior: base)
        return novo
    }

    /// Volta ao plano de antes do ajuste, que passa a valer de novo.
    func desfazer() async -> Plano? {
        guard case .aplicado(_, _, let anterior) = estado, await gravar(anterior) else { return nil }
        fechar()
        return anterior
    }

    /// Tira todos os exercícios da pausa, mais leves. Não passa pela IA nem
    /// exige premium: o plano é do usuário.
    func voltarComPausados(_ plano: Plano) async -> Plano? {
        let novo = plano.voltandoPausados()
        do {
            try await planRepository.aplicarAjuste(novo)
            falhouAoVoltar = false
            return novo
        } catch {
            falhouAoVoltar = true
            return nil
        }
    }

    func fechar() {
        pedido += 1
        base = nil
        feedback = ""
        estado = .fechado
    }

    /// Uma troca de exercício deixa a proposta (ou o desfazer) velha: gravá-la
    /// apagaria a troca.
    func planoMudou(para plano: Plano) {
        let esperado: Plano? = if case .aplicado(_, let novo, _) = estado { novo } else { base }
        if let esperado, esperado != plano { fechar() }
    }

    /// Depois de treinar com o plano novo, desfazer misturaria os dois.
    func treinoComecou() {
        if case .aplicado = estado { fechar() }
    }

    private func gravar(_ plano: Plano) async -> Bool {
        do {
            try await planRepository.aplicarAjuste(plano)
            return true
        } catch {
            estado = .erro(String(localized: "Não conseguimos salvar o plano. Tente de novo."))
            return false
        }
    }

    private static let mensagemSemAjuste = String(localized: "Não conseguimos ajustar agora. Seu plano continua o mesmo.")
    private static let mensagemSemAjusteComDor = String(
        localized: "Seu plano continua o mesmo. Até conseguirmos ajustar, não faça o que doer."
    )
    private static let mensagemGenerica = String(localized: "Algo deu errado ao ajustar seu plano. Tente de novo.")
}
