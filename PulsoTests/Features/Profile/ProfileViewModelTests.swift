import Foundation
import Testing
@testable import Pulso

@MainActor
struct ProfileViewModelTests {
    private struct Falha: Error {}

    private let onboarding = MockOnboardingRepository(stored: OnboardingData(
        objetivo: Plano.exemplo.objetivo, nivel: Plano.exemplo.nivel,
        diasDisponiveis: Plano.exemplo.treinos.count, equipamento: [.halteres], pesoKg: 80
    ))
    private let planos = MockPlanRepository(stored: .exemplo)

    private func makeViewModel(workouts: MockWorkoutSessionRepository = MockWorkoutSessionRepository()) async -> ProfileViewModel {
        let viewModel = ProfileViewModel(
            plano: .exemplo, onboardingRepository: onboarding, planRepository: planos, workoutRepository: workouts
        )
        await viewModel.carregar()
        return viewModel
    }

    private var outroObjetivo: Objetivo { Plano.exemplo.objetivo == .perdaPeso ? .forca : .perdaPeso }

    private func planoNovo() -> Plano {
        var novo = Plano.exemplo
        novo.objetivo = outroObjetivo
        return novo
    }

    @Test func abreComAsRespostasSemNadaMudado() async {
        let viewModel = await makeViewModel()
        #expect(viewModel.draft.pesoKg == 80)
        #expect(!viewModel.mudou)
        #expect(!viewModel.planoFicouVelho)
    }

    /// O que a tela de edição faz: muda uma cópia e salva só a resposta dela.
    private func editar(
        _ etapa: OnboardingStep, em viewModel: ProfileViewModel, _ mudanca: (inout OnboardingDraft) -> Void
    ) async -> String? {
        var editado = viewModel.draft
        mudanca(&editado)
        return await viewModel.salvar(etapa, de: editado)
    }

    @Test func salvarOPesoGravaNaHoraSemEnvelhecerOPlano() async {
        let viewModel = await makeViewModel()
        #expect(await editar(.peso, em: viewModel) { $0.pesoKg = 76 } == nil)
        #expect(onboarding.stored?.pesoKg == 76)
        #expect(viewModel.pesoMudou)
        #expect(!viewModel.mudou)
        #expect(!viewModel.planoFicouVelho)
        #expect(planos.stored == .exemplo)
    }

    @Test func pesoInvalidoNaoSalva() async {
        let viewModel = await makeViewModel()
        #expect(await editar(.peso, em: viewModel) { $0.pesoKg = 5 } == "Informe um peso entre 30 e 250 kg")
        #expect(onboarding.stored?.pesoKg == 80)
        #expect(viewModel.draft.pesoKg == 80)
    }

    @Test func salvarADorGravaNaHoraEAindaOferecePlanoNovo() async {
        planos.planoNovo = planoNovo()
        let viewModel = await makeViewModel()
        #expect(await editar(.dor, em: viewModel) { $0.dor = "Dor no ombro" } == nil)
        #expect(onboarding.stored?.dor == "Dor no ombro")
        #expect(!viewModel.mudou)
        #expect(viewModel.planoFicouVelho)
        await viewModel.montarPlano()
        #expect(planos.ultimoPedidoDeNovo?.dor == "Dor no ombro")
    }

    @Test func salvarUmaRespostaNaoGravaOFocoAindaEmAberto() async {
        let viewModel = await makeViewModel()
        viewModel.mudar { $0.objetivo = outroObjetivo }
        #expect(await editar(.dor, em: viewModel) { $0.dor = "Dor no ombro" } == nil)
        #expect(onboarding.stored?.objetivo == Plano.exemplo.objetivo)
        #expect(viewModel.draft.objetivo == outroObjetivo)
        #expect(viewModel.mudou)
    }

    @Test func falhaAoSalvarAvisaENaoMudaNada() async {
        onboarding.saveError = Falha()
        let viewModel = await makeViewModel()
        #expect(await editar(.dor, em: viewModel) { $0.dor = "Dor no ombro" } != nil)
        #expect(viewModel.draft.dor == nil)
        #expect(!viewModel.planoFicouVelho)
    }

    @Test func mudarOFocoPropoeEAceitarGravaPlanoERespostas() async {
        planos.planoNovo = planoNovo()
        let viewModel = await makeViewModel()
        viewModel.mudar { $0.objetivo = outroObjetivo }
        #expect(viewModel.planoFicouVelho)

        await viewModel.montarPlano()
        #expect(viewModel.estado == .proposta(planoNovo()))
        #expect(planos.ultimoPedidoDeNovo?.objetivo == outroObjetivo)
        // Nada muda antes de aceitar.
        #expect(planos.stored == .exemplo)
        #expect(onboarding.stored?.objetivo == Plano.exemplo.objetivo)

        #expect(await viewModel.aceitar() == planoNovo())
        #expect(planos.stored == planoNovo())
        #expect(onboarding.stored?.objetivo == outroObjetivo)
    }

    @Test func recusarMantemOPlanoEAsEscolhas() async {
        planos.planoNovo = planoNovo()
        let viewModel = await makeViewModel()
        viewModel.mudar { $0.objetivo = outroObjetivo }
        await viewModel.montarPlano()
        viewModel.recusar()
        #expect(viewModel.estado == .editando)
        #expect(viewModel.draft.objetivo == outroObjetivo)
        #expect(planos.stored == .exemplo)
    }

    @Test func seAIAFalharOPlanoContinuaOMesmo() async {
        planos.generateResult = Falha()
        let viewModel = await makeViewModel()
        viewModel.mudar { $0.objetivo = outroObjetivo }
        await viewModel.montarPlano()
        #expect(viewModel.estado == .editando)
        #expect(viewModel.erro?.isEmpty == false)
        #expect(planos.stored == .exemplo)
    }

    @Test func treinoEmAndamentoImpedeTrocarDePlano() async throws {
        planos.planoNovo = planoNovo()
        let workouts = MockWorkoutSessionRepository()
        let sessao = try await workouts.start(diaIndex: 1)
        let viewModel = await makeViewModel(workouts: workouts)
        viewModel.mudar { $0.objetivo = outroObjetivo }

        // Só abrir o treino, sem registrar nada, não impede.
        await viewModel.montarPlano()
        #expect(viewModel.estado == .proposta(planoNovo()))
        viewModel.recusar()

        _ = try await workouts.logSerie(
            RegistroSerie(id: "s", exercicioId: "1", numero: 1, cargaKg: 10, repeticoes: 10, rpe: nil, completedAt: .now),
            in: sessao.id
        )
        await viewModel.montarPlano()
        #expect(viewModel.estado == .editando)
        #expect(viewModel.erro?.contains("treino em andamento") == true)
    }
}
