import Foundation
import Testing
@testable import Pulso

@MainActor
struct ExerciseSwapViewModelTests {
    private let onboarding = OnboardingData(
        objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres, .elasticos]
    )

    private func makeViewModel(
        repository: MockPlanRepository = MockPlanRepository(stored: .exemplo),
        onboarding: OnboardingData?? = nil
    ) -> (ExerciseSwapViewModel, MockPlanRepository) {
        let stored = onboarding ?? self.onboarding
        return (
            ExerciseSwapViewModel(
                exercicio: Plano.exemplo.treinos[0].exercicios[0],
                planRepository: repository,
                onboardingRepository: MockOnboardingRepository(stored: stored)
            ),
            repository
        )
    }

    @Test func comecaOciosoESemMotivo() {
        let (viewModel, _) = makeViewModel()
        #expect(viewModel.estado == .ocioso)
        #expect(viewModel.motivo.isEmpty)
        #expect(viewModel.caracteresRestantes == ExerciseSwapViewModel.limiteMotivo)
    }

    @Test func trocaEnviaOEquipamentoDoOnboardingEOExercicio() async {
        let (viewModel, repository) = makeViewModel()
        await viewModel.trocar()

        #expect(repository.lastSubstituir?.exercicioId == "1")
        #expect(repository.lastSubstituir?.equipamento == [.halteres, .elasticos])
        guard case .trocado(let resultado) = viewModel.estado else {
            Issue.record("esperava estado trocado")
            return
        }
        #expect(resultado.plano.treinos[0].exercicios[0].id == resultado.exercicio.id)
    }

    @Test func motivoEmBrancoVaiComoNil() async {
        let (viewModel, repository) = makeViewModel()
        viewModel.motivo = "  \n "
        await viewModel.trocar()
        #expect(repository.lastSubstituir?.motivo == nil)
    }

    @Test func motivoEhAparadoECortadoNoLimite() async {
        let (viewModel, repository) = makeViewModel()
        viewModel.motivo = "  " + String(repeating: "a", count: ExerciseSwapViewModel.limiteMotivo + 50)
        await viewModel.trocar()
        #expect(repository.lastSubstituir?.motivo?.count == ExerciseSwapViewModel.limiteMotivo)
    }

    @Test func semOnboardingMostraErroDeEquipamentoSemChamarORepositorio() async {
        let (viewModel, repository) = makeViewModel(onboarding: .some(nil))
        await viewModel.trocar()

        #expect(viewModel.estado == .erro(TrocaExercicioErro.semEquipamento.errorDescription!))
        #expect(repository.lastSubstituir == nil)
    }

    @Test func erroTipadoExpoeAMensagemAmigavel() async {
        let repository = MockPlanRepository(stored: .exemplo)
        repository.substituirError = TrocaExercicioErro.semAlternativa
        let (viewModel, _) = makeViewModel(repository: repository)
        await viewModel.trocar()
        #expect(viewModel.estado == .erro(TrocaExercicioErro.semAlternativa.errorDescription!))
    }

    @Test func erroDesconhecidoTambemMostraMensagem() async {
        struct ErroQualquer: Error {}
        let repository = MockPlanRepository(stored: .exemplo)
        repository.substituirError = ErroQualquer()
        let (viewModel, _) = makeViewModel(repository: repository)
        await viewModel.trocar()

        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
    }

    @Test func tentarDeNovoDepoisDoErroFunciona() async {
        let repository = MockPlanRepository(stored: .exemplo)
        repository.substituirError = TrocaExercicioErro.semConexao
        let (viewModel, _) = makeViewModel(repository: repository)
        await viewModel.trocar()
        #expect(viewModel.estado == .erro(TrocaExercicioErro.semConexao.errorDescription!))

        repository.substituirError = nil
        await viewModel.trocar()
        if case .trocado = viewModel.estado {} else { Issue.record("esperava estado trocado") }
    }
}
