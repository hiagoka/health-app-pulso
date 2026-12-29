import Foundation
import Observation

/// Edição das respostas do onboarding depois que já existe um plano. Mudar o
/// foco, por exemplo, não mexe no plano sozinho: o usuário pede um novo, vê
/// como ficou e só então ele toma o lugar do atual.
@MainActor
@Observable
final class ProfileViewModel {
    enum Estado: Equatable {
        case editando
        case montando
        /// Ainda não está gravado.
        case proposta(Plano)
    }

    let plano: Plano
    private(set) var draft: OnboardingDraft
    private(set) var estado: Estado = .editando
    private(set) var erro: String?

    private var salvo: OnboardingDraft
    /// As respostas de quando a tela abriu: o plano atual vem delas.
    private var inicial: OnboardingDraft
    private let onboardingRepository: any OnboardingRepository
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository

    init(
        plano: Plano,
        onboardingRepository: any OnboardingRepository,
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository
    ) {
        self.plano = plano
        self.onboardingRepository = onboardingRepository
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
        let doPlano = OnboardingDraft(
            objetivo: plano.objetivo, nivel: plano.nivel, diasDisponiveis: plano.treinos.count
        )
        draft = doPlano
        salvo = doPlano
        inicial = doPlano
    }

    /// Sem respostas legíveis, segue com o que dá para saber pelo plano.
    func carregar() async {
        guard let dados = try? await onboardingRepository.load() else { return }
        draft = OnboardingDraft(dados)
        salvo = draft
        inicial = draft
    }

    /// Há mudança ainda não gravada.
    var mudou: Bool { draft != salvo }

    /// O plano atual não serve mais para as respostas: muda tudo, menos o peso,
    /// que só entra nas cargas iniciais.
    var planoFicouVelho: Bool {
        var semPeso = draft
        semPeso.pesoKg = inicial.pesoKg
        if semPeso != inicial { return true }
        return draft.complete().map { !plano.segue($0) } ?? false
    }

    var pesoMudou: Bool { draft.pesoKg != inicial.pesoKg }

    func mudar(_ mudanca: (inout OnboardingDraft) -> Void) {
        mudanca(&draft)
        erro = nil
    }

    /// Grava só a resposta de `etapa`, sem levar junto o que ainda está em
    /// aberto na tela. Devolve o que mostrar se não der certo.
    func salvar(_ etapa: OnboardingStep, de editado: OnboardingDraft) async -> String? {
        if let invalido = editado.validate(etapa) { return invalido.errorDescription }
        var novo = salvo
        novo.adotar(etapa, de: editado)
        // Faltando outra resposta não há o que gravar: fica para o Salvar do perfil.
        if let dados = novo.complete() {
            do {
                try await onboardingRepository.save(dados)
            } catch {
                return Self.falhaAoSalvar
            }
            salvo = novo
        }
        draft.adotar(etapa, de: editado)
        erro = nil
        return nil
    }

    /// Guarda as respostas sem mexer no plano. `true` se deu certo.
    func salvar() async -> Bool {
        guard let dados = respostas() else { return false }
        return await gravar(dados)
    }

    func montarPlano() async {
        guard estado == .editando, let dados = respostas() else { return }
        erro = nil
        estado = .montando
        do {
            if try await temTreinoEmAndamento() {
                erro = String(localized: "Você tem um treino em andamento. Termine ele antes de trocar de plano.")
                estado = .editando
                return
            }
            estado = .proposta(try await planRepository.proporNovo(para: dados, noLugarDe: plano))
        } catch {
            erro = String(localized: "Não conseguimos montar o plano agora. O seu continua o mesmo.")
            estado = .editando
        }
    }

    /// Grava a proposta e as respostas. Devolve o plano que passou a valer.
    func aceitar() async -> Plano? {
        guard case .proposta(let novo) = estado, let dados = respostas(), await gravar(dados) else { return nil }
        do {
            try await planRepository.aplicarAjuste(novo)
            return novo
        } catch {
            erro = Self.falhaAoSalvar
            return nil
        }
    }

    /// Volta para as respostas, que continuam como o usuário deixou.
    func recusar() {
        erro = nil
        estado = .editando
    }

    private func respostas() -> OnboardingData? {
        if let dados = draft.complete() { return dados }
        erro = OnboardingStep.allCases.lazy.compactMap { self.draft.validate($0) }.first?.errorDescription
        return nil
    }

    private func gravar(_ dados: OnboardingData) async -> Bool {
        do {
            try await onboardingRepository.save(dados)
            salvo = draft
            erro = nil
            return true
        } catch {
            erro = Self.falhaAoSalvar
            return false
        }
    }

    /// As séries dele são dos exercícios do plano atual.
    private func temTreinoEmAndamento() async throws -> Bool {
        for treino in plano.treinos {
            if let sessao = try await workoutRepository.activeSession(diaIndex: treino.diaIndex),
               !sessao.registros.isEmpty { return true }
        }
        return false
    }

    private static let falhaAoSalvar = String(localized: "Não foi possível salvar. Tente de novo.")
}
