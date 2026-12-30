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

    @Test func buscarTrazOpcoesSemMexerNoPlano() async {
        let (viewModel, repository) = makeViewModel()
        await viewModel.buscar()

        #expect(repository.ultimasAlternativas?.exercicioId == "1")
        #expect(repository.ultimasAlternativas?.equipamento == [.halteres, .elasticos])
        #expect(repository.ultimasAlternativas?.jaVistas == [])
        #expect(viewModel.opcoes == repository.opcoesDeTroca)
        #expect(viewModel.estado == .ocioso)
        #expect(repository.stored == .exemplo)
    }

    @Test func escolherTrocaPelaOpcaoTocada() async {
        let (viewModel, repository) = makeViewModel()
        await viewModel.buscar()
        await viewModel.escolher(viewModel.opcoes[2])

        guard case .trocado(let resultado) = viewModel.estado else {
            Issue.record("esperava estado trocado")
            return
        }
        #expect(resultado.exercicio.nome == "Flexão de braço")
        #expect(repository.stored == resultado.plano)
        #expect(resultado.plano.treinos[0].exercicios[0].id == "opcao-2")
    }

    @Test func verOutrasMandaAsQueJaApareceram() async {
        let (viewModel, repository) = makeViewModel()
        await viewModel.buscar()
        let primeiras = viewModel.opcoes.map(\.exercicio.nome)
        repository.opcoesDeTroca = Array(repository.opcoesDeTroca.prefix(1))
        await viewModel.buscar()
        #expect(repository.ultimasAlternativas?.jaVistas == primeiras)
        #expect(viewModel.opcoes.count == 1)
    }

    @Test func falhaAoVerOutrasMantemAsOpcoesNaTela() async {
        let (viewModel, repository) = makeViewModel()
        await viewModel.buscar()
        repository.alternativasError = TrocaExercicioErro.semAlternativa
        await viewModel.buscar()
        #expect(viewModel.estado == .erro(TrocaExercicioErro.semAlternativa.errorDescription!))
        #expect(viewModel.opcoes.count == 4)
    }

    @Test func falhaAoGravarAvisaEDeixaEscolherDeNovo() async {
        struct ErroQualquer: Error {}
        let (viewModel, repository) = makeViewModel()
        await viewModel.buscar()
        repository.substituirError = ErroQualquer()
        await viewModel.escolher(viewModel.opcoes[0])
        guard case .erro(let mensagem) = viewModel.estado else {
            Issue.record("esperava estado de erro")
            return
        }
        #expect(!mensagem.isEmpty)
        #expect(!viewModel.ocupado)
        #expect(repository.stored == .exemplo)
    }

    @Test func motivoEmBrancoVaiComoNil() async {
        let (viewModel, repository) = makeViewModel()
        viewModel.motivo = "  \n "
        await viewModel.buscar()
        #expect(repository.ultimasAlternativas != nil)
        #expect(repository.ultimasAlternativas?.motivo == nil)
    }

    @Test func motivoEhAparadoECortadoNoLimite() async {
        let (viewModel, repository) = makeViewModel()
        viewModel.motivo = "  " + String(repeating: "a", count: ExerciseSwapViewModel.limiteMotivo + 50)
        await viewModel.buscar()
        #expect(repository.ultimasAlternativas?.motivo?.count == ExerciseSwapViewModel.limiteMotivo)
    }

    @Test func semOnboardingMostraErroDeEquipamentoSemChamarORepositorio() async {
        let (viewModel, repository) = makeViewModel(onboarding: .some(nil))
        await viewModel.buscar()

        #expect(viewModel.estado == .erro(TrocaExercicioErro.semEquipamento.errorDescription!))
        #expect(repository.ultimasAlternativas == nil)
    }

    @Test func tentarDeNovoDepoisDoErroFunciona() async {
        let (viewModel, repository) = makeViewModel()
        repository.alternativasError = TrocaExercicioErro.semConexao
        await viewModel.buscar()
        #expect(viewModel.estado == .erro(TrocaExercicioErro.semConexao.errorDescription!))

        repository.alternativasError = nil
        await viewModel.buscar()
        #expect(viewModel.opcoes.count == 4)
    }
}
