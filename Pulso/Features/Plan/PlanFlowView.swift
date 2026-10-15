import SwiftUI

/// `NavigationStack` da semana do plano: a lista de dias, a execução do
/// treino, e o resumo ao concluir. Também abre o ajuste semanal (premium).
struct PlanFlowView: View {
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository
    private let entitlementService: any EntitlementService

    @State private var plano: Plano
    @State private var path: [WorkoutRoute] = []
    @State private var mostrandoAjuste = false

    init(
        plano: Plano,
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        entitlementService: any EntitlementService
    ) {
        _plano = State(initialValue: plano)
        self.planRepository = planRepository
        self.workoutRepository = workoutRepository
        self.entitlementService = entitlementService
    }

    var body: some View {
        NavigationStack(path: $path) {
            PlanWeekView(plano: plano) { treino in
                path.append(.session(treino))
            }
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: "Ajustar plano", variant: .secondary) {
                    mostrandoAjuste = true
                }
                .requiresPremium(feature: .ajustarPlano, entitlement: entitlementService)
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.sm)
                .background(Theme.Colors.background)
            }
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
                    WorkoutSummaryView(treino: treino, sessao: sessao) {
                        path.removeAll()
                    }
                }
            }
        }
        .sheet(isPresented: $mostrandoAjuste) {
            PlanAdjustmentView(
                plano: plano,
                planRepository: planRepository,
                workoutRepository: workoutRepository
            ) { ajustado in
                plano = ajustado
            }
        }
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
}

#Preview("Free") {
    PlanFlowView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}
