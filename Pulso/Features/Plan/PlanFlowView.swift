import SwiftUI

/// `NavigationStack` da semana do plano: a lista de dias, a execução do
/// treino, e o resumo ao concluir. Guarda também o ajuste do plano (premium),
/// que sobrevive a entrar e sair de um treino.
struct PlanFlowView: View {
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository
    private let entitlementService: any EntitlementService

    @Environment(AppContainer.self) private var container
    @Environment(\.scenePhase) private var scenePhase
    @State private var plano: Plano
    @State private var semanaViewModel: PlanWeekViewModel
    @State private var path: [WorkoutRoute] = []
    @State private var mostrandoPerfil = false
    @State private var ajuste: PlanAdjustmentViewModel

    init(
        plano: Plano,
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        entitlementService: any EntitlementService
    ) {
        _plano = State(initialValue: plano)
        _semanaViewModel = State(initialValue: PlanWeekViewModel(workoutRepository: workoutRepository))
        _ajuste = State(initialValue: PlanAdjustmentViewModel(
            planRepository: planRepository, workoutRepository: workoutRepository
        ))
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
        self.entitlementService = entitlementService
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let semana = semanaViewModel.semana {
                    PlanWeekView(
                        plano: plano,
                        semana: semana,
                        repetidos: semanaViewModel.repetidos,
                        calendario: semanaViewModel.calendario,
                        diasDeTreino: semanaViewModel.diasDeTreino,
                        entitlementService: entitlementService,
                        onComecarTreino: {
                            ajuste.treinoComecou()
                            path.append(.session($0))
                        },
                        onOrdenar: { semanaViewModel.ordenar($0, plano: plano) },
                        onEscolherDias: { semanaViewModel.escolherDias($0, plano: plano) },
                        ajuste: ajuste,
                        onPlano: { plano = $0 },
                        onPerfil: { mostrandoPerfil = true }
                    )
                } else {
                    Theme.Colors.background.ignoresSafeArea()
                }
            }
            // Ao abrir e ao voltar de um treino.
            .onAppear { recarregarSemana() }
            .navigationDestination(for: WorkoutRoute.self) { route in
                switch route {
                case .session(let treino):
                    WorkoutSessionView(
                        treino: treino,
                        repository: workoutRepository,
                        onPlanoAtualizado: { plano = $0 }
                    ) { treino, sessao in
                        path.append(.summary(treino, sessao))
                    }
                case .summary(let treino, let sessao):
                    WorkoutSummaryView(treino: treino, sessao: sessao, repository: workoutRepository) {
                        path.removeAll()
                    }
                }
            }
        }
        .sheet(isPresented: $mostrandoPerfil) {
            ProfileView(
                viewModel: ProfileViewModel(
                    plano: plano,
                    onboardingRepository: container.onboardingRepository,
                    planRepository: planRepository,
                    workoutRepository: workoutRepository
                ),
                entitlementService: entitlementService
            ) { plano = $0 }
        }
        .onChange(of: plano) {
            ajuste.planoMudou(para: plano)
            recarregarSemana()
        }
        // A semana pode ter virado com o app em segundo plano.
        .onChange(of: scenePhase) { _, fase in
            if fase == .active { recarregarSemana() }
        }
    }

    private func recarregarSemana() {
        Task { await semanaViewModel.carregar(plano: plano) }
    }
}

enum WorkoutRoute: Hashable {
    case session(Treino)
    case summary(Treino, SessaoTreino)
}

#Preview("Premium") {
    PlanFlowView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.premium
    )
    .environment(AppContainer.preview())
}

#Preview("Free") {
    PlanFlowView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
    .environment(AppContainer.preview())
}
