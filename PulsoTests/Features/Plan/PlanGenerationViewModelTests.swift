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

    private func gerarComAnterior(_ mudar: (inout OnboardingData) -> Void) async -> PlanGenerationViewModel {
        let plano = Plano.exemplo
        var respostas = OnboardingData(
            objetivo: plano.objetivo, nivel: plano.nivel, diasDisponiveis: plano.treinos.count, equipamento: [.halteres]
        )
        mudar(&respostas)
        let repository = MockPlanRepository(stored: plano)
        repository.planoAnterior = true
        let viewModel = PlanGenerationViewModel(onboarding: respostas, repository: repository)
        await viewModel.gerar()
        return viewModel
    }

    @Test func planoAnteriorComOutrasRespostasAvisaAntesDeSeguir() async {
        let outroObjetivo = await gerarComAnterior { $0.objetivo = $0.objetivo == .forca ? .perdaPeso : .forca }
        let outroNivel = await gerarComAnterior { $0.nivel = $0.nivel == .avancado ? .iniciante : .avancado }
        let outrosDias = await gerarComAnterior { $0.diasDisponiveis += 1 }
        for viewModel in [outroObjetivo, outroNivel, outrosDias] {
            #expect(viewModel.estado == .anterior(.exemplo))
            viewModel.continuarComAnterior()
            #expect(viewModel.estado == .sucesso(.exemplo))
        }
    }

    @Test func planoAnteriorComAsMesmasRespostasSegueSemAviso() async {
        // Caso comum: a primeira resposta se perdeu no caminho e a pessoa tentou de novo.
        #expect(await gerarComAnterior { _ in }.estado == .sucesso(.exemplo))
    }

    @Test func planoNovoNuncaAvisa() async {
        let viewModel = PlanGenerationViewModel(
            onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 7, equipamento: [.halteres]),
            repository: MockPlanRepository(stored: .exemplo)
        )
        await viewModel.gerar()
        #expect(viewModel.estado == .sucesso(.exemplo))
    }

    @Test func reservaEOferecidaSemSerSalva() async throws {
        let repository = MockPlanRepository()
        repository.planoReserva = .exemplo
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        #expect(viewModel.estado == .reserva(.exemplo))
        #expect(repository.stored == nil)
    }

    @Test func usarReservaSalvaESegueParaOPlano() async {
        let repository = MockPlanRepository()
        repository.planoReserva = .exemplo
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        await viewModel.usarReserva()
        #expect(viewModel.estado == .sucesso(.exemplo))
        #expect(repository.stored == .exemplo)
    }

    @Test func falhaAoSalvarAReservaMantemOPlanoOferecido() async {
        let repository = MockPlanRepository()
        repository.planoReserva = .exemplo
        repository.usarReservaError = PlanoErro.desconhecido
        let viewModel = PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        await viewModel.gerar()
        await viewModel.usarReserva()
        #expect(viewModel.estado == .reserva(.exemplo))
        #expect(viewModel.falhaAoSalvarReserva)

        repository.usarReservaError = nil
        await viewModel.usarReserva()
        #expect(viewModel.estado == .sucesso(.exemplo))
        #expect(viewModel.falhaAoSalvarReserva == false)
    }

    @Test func planoAnteriorComDorAvisaMesmoSeguindoAsOutrasRespostas() async {
        let plano = Plano.exemplo
        let repository = MockPlanRepository(stored: plano)
        repository.planoAnterior = true
        let viewModel = PlanGenerationViewModel(
            onboarding: OnboardingData(
                objetivo: plano.objetivo, nivel: plano.nivel, diasDisponiveis: plano.treinos.count,
                equipamento: [.halteres], dor: "Dor no ombro"
            ),
            repository: repository
        )
        await viewModel.gerar()
        #expect(viewModel.estado == .anterior(plano))
    }
}
