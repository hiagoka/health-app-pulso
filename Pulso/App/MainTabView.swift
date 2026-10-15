import SwiftUI

/// Navegação principal depois que existe um plano: aba do plano e aba de
/// progresso.
struct MainTabView: View {
    let plano: Plano
    let planRepository: any PlanRepository
    let workoutRepository: any WorkoutSessionRepository
    let entitlementService: any EntitlementService

    var body: some View {
        TabView {
            PlanFlowView(
                plano: plano,
                planRepository: planRepository,
                workoutRepository: workoutRepository,
                entitlementService: entitlementService
            )
            .tabItem { Label("Plano", systemImage: "list.bullet.rectangle") }

            ProgressoView(
                planRepository: planRepository,
                workoutRepository: workoutRepository,
                entitlementService: entitlementService
            )
            .tabItem { Label("Progresso", systemImage: "chart.line.uptrend.xyaxis") }
        }
        .tint(Theme.Colors.primary)
    }
}

#Preview {
    MainTabView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico()),
        entitlementService: MockEntitlementService.premium
    )
}
