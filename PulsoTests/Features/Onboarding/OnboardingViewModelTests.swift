import Foundation
import Testing
@testable import Pulso

@MainActor
struct OnboardingViewModelTests {
    private struct SaveFailure: Error {}

    @MainActor
    private final class CompletionBox {
        var data: OnboardingData?
        var calls = 0
    }

    private func makeViewModel(
        repository: MockOnboardingRepository = MockOnboardingRepository(),
        box: CompletionBox = CompletionBox()
    ) -> OnboardingViewModel {
        OnboardingViewModel(repository: repository) { data in
            box.data = data
            box.calls += 1
        }
    }

    private func fillAll(_ viewModel: OnboardingViewModel) {
        viewModel.selectObjetivo(.ganhoMassa)
        viewModel.advance()
        viewModel.selectNivel(.intermediario)
        viewModel.advance()
        viewModel.selectDias(4)
        viewModel.advance()
        viewModel.toggleEquipamento(.halteres)
    }

    @Test func comecaNaPrimeiraEtapaSemPoderContinuar() {
        let viewModel = makeViewModel()
        #expect(viewModel.currentStep == .objetivo)
        #expect(viewModel.canContinue == false)
        #expect(viewModel.canGoBack == false)
    }

    @Test func continuarSoHabilitaDepoisDeResponderAEtapa() {
        let viewModel = makeViewModel()
        viewModel.selectObjetivo(.forca)
        #expect(viewModel.canContinue)
    }

    @Test func avancarComEtapaInvalidaNaoMudaDeEtapaEMostraErro() {
        let viewModel = makeViewModel()
        viewModel.advance()
        #expect(viewModel.currentStep == .objetivo)
        #expect(viewModel.errorMessage == "Selecione um objetivo")
    }

    @Test func percorreAsEtapasNaOrdem() {
        let viewModel = makeViewModel()
        viewModel.selectObjetivo(.forca)
        viewModel.advance()
        #expect(viewModel.currentStep == .nivel)
        viewModel.selectNivel(.avancado)
        viewModel.advance()
        #expect(viewModel.currentStep == .diasDisponiveis)
        viewModel.selectDias(5)
        viewModel.advance()
        #expect(viewModel.currentStep == .equipamento)
        viewModel.toggleEquipamento(.nenhum)
        viewModel.advance()
        #expect(viewModel.currentStep == .peso)
    }

    @Test func pesoAceitaVirgulaOuPontoEVazio() {
        #expect(StepPesoView.valor("82,5") == 82.5)
        #expect(StepPesoView.valor("82.5") == 82.5)
        #expect(StepPesoView.valor("") == nil)
    }

    @Test func voltarPreservaAsRespostas() {
        let viewModel = makeViewModel()
        fillAll(viewModel)
        viewModel.back()
        viewModel.back()
        #expect(viewModel.currentStep == .nivel)
        #expect(viewModel.draft.objetivo == .ganhoMassa)
        #expect(viewModel.draft.nivel == .intermediario)
        #expect(viewModel.draft.diasDisponiveis == 4)
        #expect(viewModel.draft.equipamento == [.halteres])
        #expect(viewModel.canContinue)
    }

    @Test func voltarNaPrimeiraEtapaNaoFazNada() {
        let viewModel = makeViewModel()
        viewModel.back()
        #expect(viewModel.currentStep == .objetivo)
    }

    @Test func equipamentoEMultiplaEscolha() {
        let viewModel = makeViewModel()
        viewModel.toggleEquipamento(.halteres)
        viewModel.toggleEquipamento(.kettlebell)
        #expect(viewModel.draft.equipamento == [.halteres, .kettlebell])
        viewModel.toggleEquipamento(.halteres)
        #expect(viewModel.draft.equipamento == [.kettlebell])
    }

    @Test func escolhaUnicaSubstituiARespostaAnterior() {
        let viewModel = makeViewModel()
        viewModel.selectObjetivo(.forca)
        viewModel.selectObjetivo(.perdaPeso)
        #expect(viewModel.draft.objetivo == .perdaPeso)
        viewModel.selectDias(2)
        viewModel.selectDias(6)
        #expect(viewModel.draft.diasDisponiveis == 6)
    }

    @Test func naUltimaEtapaAvancarAbreAConfirmacao() {
        let viewModel = makeViewModel()
        fillAll(viewModel)
        viewModel.advance()
        #expect(viewModel.currentStep == .peso)
        #expect(viewModel.canContinue) // opcional
        viewModel.advance()
        #expect(viewModel.currentStep == .dor)
        #expect(viewModel.canContinue) // opcional
        viewModel.advance()
        #expect(viewModel.path == [.confirmation])
    }

    @Test func confirmarSalvaEAvisaQueTerminou() async {
        let repository = MockOnboardingRepository()
        let box = CompletionBox()
        let viewModel = makeViewModel(repository: repository, box: box)
        fillAll(viewModel)
        await viewModel.confirm()

        let esperado = OnboardingData(
            objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 4, equipamento: [.halteres]
        )
        #expect(repository.stored == esperado)
        #expect(box.data == esperado)
        #expect(box.calls == 1)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.isSaving == false)
    }

    @Test func falhaAoSalvarMostraErroENaoConclui() async {
        let repository = MockOnboardingRepository()
        repository.saveError = SaveFailure()
        let box = CompletionBox()
        let viewModel = makeViewModel(repository: repository, box: box)
        fillAll(viewModel)
        await viewModel.confirm()

        #expect(box.calls == 0)
        #expect(repository.stored == nil)
        #expect(viewModel.errorMessage == "Não foi possível salvar suas respostas. Tente de novo.")
        #expect(viewModel.isSaving == false)
    }

    @Test func confirmarComRascunhoIncompletoNaoSalva() async {
        let repository = MockOnboardingRepository()
        let viewModel = makeViewModel(repository: repository)
        viewModel.selectObjetivo(.forca)
        await viewModel.confirm()

        #expect(repository.saveCount == 0)
        #expect(viewModel.errorMessage == "Selecione seu nível")
    }

    @Test func labelsDeExibicaoEstaoEmPortugues() {
        #expect(Objetivo.perdaPeso.displayName == "Perda de peso")
        #expect(Nivel.intermediario.displayName == "Intermediário")
        #expect(Equipamento.nenhum.displayName == "Nenhum (peso do corpo)")
        #expect(OnboardingDraft.diasDisplayName(1) == "1 dia")
        #expect(OnboardingDraft.diasDisplayName(3) == "3 dias")
    }

    @Test func todoValorDoDominioTemLabel() {
        for objetivo in Objetivo.allCases { #expect(!objetivo.displayName.isEmpty) }
        for nivel in Nivel.allCases { #expect(!nivel.displayName.isEmpty) }
        for item in Equipamento.allCases { #expect(!item.displayName.isEmpty) }
    }
}
