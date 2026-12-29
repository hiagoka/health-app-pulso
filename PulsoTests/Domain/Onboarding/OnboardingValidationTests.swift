import Foundation
import Testing
@testable import Pulso

struct OnboardingValidationTests {
    private var completo: OnboardingDraft {
        OnboardingDraft(
            objetivo: .forca,
            nivel: .intermediario,
            diasDisponiveis: 3,
            equipamento: [.halteres]
        )
    }

    @Test func rascunhoVazioEInvalidoEmTodasAsEtapas() {
        let vazio = OnboardingDraft()
        #expect(vazio.validate(.objetivo) == .objetivoNaoSelecionado)
        #expect(vazio.validate(.nivel) == .nivelNaoSelecionado)
        #expect(vazio.validate(.diasDisponiveis) == .diasNaoSelecionado)
        #expect(vazio.validate(.equipamento) == .equipamentoVazio)
    }

    @Test(arguments: Objetivo.allCases)
    func objetivoSelecionadoEValido(objetivo: Objetivo) {
        var draft = OnboardingDraft()
        draft.objetivo = objetivo
        #expect(draft.validate(.objetivo) == nil)
    }

    @Test(arguments: Nivel.allCases)
    func nivelSelecionadoEValido(nivel: Nivel) {
        var draft = OnboardingDraft()
        draft.nivel = nivel
        #expect(draft.validate(.nivel) == nil)
    }

    @Test(arguments: 1...7)
    func diasDeUmASeteSaoValidos(dias: Int) {
        var draft = OnboardingDraft()
        draft.diasDisponiveis = dias
        #expect(draft.validate(.diasDisponiveis) == nil)
    }

    @Test(arguments: [0, -1, -10])
    func diasAbaixoDoMinimoSaoInvalidos(dias: Int) {
        var draft = OnboardingDraft()
        draft.diasDisponiveis = dias
        #expect(draft.validate(.diasDisponiveis) == .diasAbaixoDoMinimo)
    }

    @Test(arguments: [8, 9, 100])
    func diasAcimaDoMaximoSaoInvalidos(dias: Int) {
        var draft = OnboardingDraft()
        draft.diasDisponiveis = dias
        #expect(draft.validate(.diasDisponiveis) == .diasAcimaDoMaximo)
    }

    @Test func equipamentoComUmOuMaisItensEValido() {
        var draft = OnboardingDraft()
        draft.equipamento = [.nenhum]
        #expect(draft.validate(.equipamento) == nil)
        draft.equipamento = Equipamento.allCases
        #expect(draft.validate(.equipamento) == nil)
    }

    @Test func pesoEOpcionalMasTemLimites() {
        var draft = completo
        #expect(draft.validate(.peso) == nil)
        for (peso, valido) in [(30, true), (82.5, true), (250, true), (29.9, false), (251, false), (0, false)] {
            draft.pesoKg = peso
            #expect((draft.validate(.peso) == nil) == valido)
            #expect((draft.complete() != nil) == valido)
        }
    }

    @Test func dorEOpcionalESoEspacosEhNaoTer() {
        #expect(completo.validate(.dor) == nil)
        #expect(OnboardingDraft.limparDor(" \n ") == nil)
        #expect(OnboardingDraft.limparDor(" dor no joelho ") == "dor no joelho")
    }

    @Test func rascunhoDeRespostasDadasVoltaIgual() {
        let data = OnboardingData(
            objetivo: .perdaPeso, nivel: .avancado, diasDisponiveis: 5, equipamento: [.kettlebell], pesoKg: 70,
            dor: "Dor no ombro"
        )
        #expect(OnboardingDraft(data).complete() == data)
    }

    @Test func mensagensEstaoEmPortuguesComoNoGuia() {
        #expect(OnboardingValidationError.diasAbaixoDoMinimo.errorDescription
            == "Selecione ao menos 1 dia por semana")
        #expect(OnboardingValidationError.diasAcimaDoMaximo.errorDescription
            == "No máximo 7 dias por semana")
        #expect(OnboardingValidationError.equipamentoVazio.errorDescription
            == "Selecione ao menos um equipamento")
    }

    @Test func todosOsErrosTemMensagemNaoVazia() {
        let erros: [OnboardingValidationError] = [
            .objetivoNaoSelecionado, .nivelNaoSelecionado, .diasNaoSelecionado,
            .diasAbaixoDoMinimo, .diasAcimaDoMaximo, .equipamentoVazio, .pesoForaDoLimite,
        ]
        for erro in erros {
            #expect(erro.errorDescription?.isEmpty == false)
        }
    }

    @Test func rascunhoCompletoGeraOnboardingData() {
        let data = completo.complete()
        #expect(data == OnboardingData(
            objetivo: .forca, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres]
        ))
    }

    @Test func rascunhoIncompletoNaoGeraOnboardingData() {
        var draft = completo
        draft.equipamento = []
        #expect(draft.complete() == nil)
        draft = completo
        draft.diasDisponiveis = 8
        #expect(draft.complete() == nil)
    }

    @Test func etapasSeguemAOrdemDoWizard() {
        #expect(OnboardingStep.allCases == [.objetivo, .nivel, .diasDisponiveis, .equipamento, .peso, .dor])
        #expect(OnboardingStep.objetivo.isFirst)
        #expect(OnboardingStep.dor.isLast)
        #expect(OnboardingStep.objetivo.previous == nil)
        #expect(OnboardingStep.dor.next == nil)
        #expect(OnboardingStep.nivel.next == .diasDisponiveis)
    }
}
