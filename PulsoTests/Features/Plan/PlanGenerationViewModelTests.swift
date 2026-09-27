import Testing
@testable import Pulso

@MainActor
struct PlanGenerationViewModelTests {
    private let onboarding = OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres])

    @Test func comecaCarregando() {
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: MockPlanRepository(stored: .exemplo))
        #expect(viewModel.estado == .carregando)
    }

    @Test func sucessoExpoeOPlano() async {
        let repository = MockPlanRepository(stored: .exemplo)
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        #expect(viewModel.estado == .sucesso(.exemplo))
    }

    @Test func erroTipadoExpoeAMensagemAmigavel() async {
        let repository = MockPlanRepository()
        repository.generateResult = PlanoErro.semConexao
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        #expect(viewModel.estado == .erro(PlanoErro.semConexao.errorDescription!))
    }

    @Test func erroDesconhecidoTambemMostraMensagem() async {
        struct ErroQualquer: Error {}
        let repository = MockPlanRepository()
        repository.generateResult = ErroQualquer()
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
    }

    @Test func tentarDeNovoRefazAChamada() async {
        let repository = MockPlanRepository(stored: .exemplo)
        repository.generateResult = PlanoErro.semConexao
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        #expect(viewModel.estado == .erro(PlanoErro.semConexao.errorDescription!))

        repository.generateResult = nil
        await viewModel.gerar()
        #expect(viewModel.estado == .sucesso(.exemplo))
    }
}
