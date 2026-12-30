import Foundation
import Testing
@testable import Pulso

@MainActor
struct WorkoutSessionLoadSuggestionTests {
    private let planos = MockPlanRepository(stored: .exemplo)

    private func makeViewModel(dor: String? = nil, concluidas: [SessaoTreino] = []) async -> WorkoutSessionViewModel {
        let viewModel = WorkoutSessionViewModel(
            treino: .exemplo, repository: MockWorkoutSessionRepository(concluidas: concluidas)
        )
        viewModel.planRepository = planos
        viewModel.onboardingRepository = MockOnboardingRepository(stored: OnboardingData(
            objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.halteres], dor: dor
        ))
        await viewModel.carregar()
        return viewModel
    }

    /// Faz a série `numero` do supino e dá a nota.
    private func fazer(_ numero: Int, carga: Double = 40, rpe: Int, em viewModel: WorkoutSessionViewModel) async {
        await viewModel.logSerie(exercicio: viewModel.exercicios[0], numero: numero, cargaKg: carga, repeticoes: 10)
        await viewModel.anotarEsforco(rpe)
    }

    @Test func aceitarPreencheAProximaEUsarLevaParaOPlano() async {
        let viewModel = await makeViewModel()
        #expect(viewModel.sugestao == nil)
        await fazer(1, rpe: 3, em: viewModel)
        #expect(viewModel.sugestao?.cargaKg == 42.5)
        let supino = viewModel.exercicios[0]
        #expect(viewModel.cargaAceita(for: supino, numero: 2) == nil)

        viewModel.alternarSugestao()
        #expect(viewModel.cargaAceita(for: supino, numero: 2) == 42.5)
        #expect(await viewModel.guardarCargaNoPlano() == nil) // ainda não usou
        #expect(planos.stored == .exemplo)

        await fazer(2, carga: 42.5, rpe: 8, em: viewModel)
        #expect(await viewModel.guardarCargaNoPlano() == planos.stored)
        #expect(planos.stored?.treinos[0].exercicios[0].cargaAlvoKg == 42.5)
        #expect(viewModel.exercicios[0].cargaAlvoKg == 42.5)
        #expect(viewModel.sugestao == nil)
        #expect(await viewModel.guardarCargaNoPlano() == nil)
    }

    @Test func ignorarDesfazerOuManterOPesoNaoMudaOPlano() async {
        for caso in ["ignorar", "desfazer", "mesmo peso", "outra nota"] {
            let viewModel = await makeViewModel()
            await fazer(1, rpe: 3, em: viewModel)
            switch caso {
            case "ignorar": break
            case "desfazer":
                viewModel.alternarSugestao()
                viewModel.alternarSugestao()
            case "outra nota":
                viewModel.alternarSugestao()
                await viewModel.anotarEsforco(8)
                #expect(viewModel.sugestao == nil)
            default: viewModel.alternarSugestao()
            }
            await fazer(2, carga: caso == "mesmo peso" ? 40 : 42.5, rpe: 8, em: viewModel)
            #expect(await viewModel.guardarCargaNoPlano() == nil, "\(caso)")
            #expect(planos.stored == .exemplo, "\(caso)")
        }
    }

    /// A academia pode não ter o peso sugerido.
    @Test func usarUmPesoPertoDoSugeridoLevaEleParaOPlano() async {
        for (rpe, usado) in [(3, 44.0), (10, 36)] {
            let viewModel = await makeViewModel()
            await fazer(1, rpe: rpe, em: viewModel)
            viewModel.alternarSugestao()
            await fazer(2, carga: usado, rpe: 8, em: viewModel)
            let plano = await viewModel.guardarCargaNoPlano()
            #expect(plano?.treinos[0].exercicios[0].cargaAlvoKg == usado)
        }
    }

    @Test func soNaPrimeiraVezDoExercicio() async {
        let serie = RegistroSerie(id: "r", exercicioId: "1", numero: 1, cargaKg: 40, repeticoes: 8, rpe: 3, completedAt: .now)
        let feita = SessaoTreino(id: "s", diaIndex: 1, iniciadaEm: .now, concluidaEm: .now, registros: [serie])
        let viewModel = await makeViewModel(concluidas: [feita])
        await fazer(1, rpe: 3, em: viewModel)
        #expect(viewModel.sugestao == nil)
    }

    @Test func comDorNoPerfilSoSugereAliviar() async {
        let viewModel = await makeViewModel(dor: "Dor no joelho")
        await fazer(1, rpe: 3, em: viewModel)
        #expect(viewModel.sugestao == nil)
        await viewModel.anotarEsforco(10)
        #expect(viewModel.sugestao?.cargaKg == 37.5)
    }

    @Test func depoisDaUltimaSerieNaoHaProximaParaSugerir() async {
        let viewModel = await makeViewModel()
        for numero in 1...viewModel.exercicios[0].series { await fazer(numero, rpe: 3, em: viewModel) }
        #expect(viewModel.sugestao == nil)
    }

    @Test func falhaAoGravarOPlanoNaoAtrapalhaOTreino() async {
        struct Falha: Error {}
        planos.aplicarAjusteError = Falha()
        let viewModel = await makeViewModel()
        await fazer(1, rpe: 3, em: viewModel)
        viewModel.alternarSugestao()
        await fazer(2, carga: 42.5, rpe: 8, em: viewModel)
        #expect(await viewModel.guardarCargaNoPlano() == nil)
        #expect(viewModel.estado == .pronto)
        #expect(viewModel.seriesFeitas == 2)
    }
}
