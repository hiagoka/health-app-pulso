import SwiftUI

/// Aba de Progresso. O histórico recente é grátis; gráficos e recordes são
/// premium: quem é free vê esse bloco desfocado e o toque abre o paywall.
struct ProgressoView: View {
    @State private var viewModel: ProgressoViewModel
    private let entitlementService: any EntitlementService

    init(
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        entitlementService: any EntitlementService
    ) {
        _viewModel = State(
            initialValue: ProgressoViewModel(planRepository: planRepository, workoutRepository: workoutRepository)
        )
        self.entitlementService = entitlementService
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.background)
            .onAppear { Task { await viewModel.carregar() } }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.estado {
        case .carregando:
            ProgressView().tint(Theme.Colors.primary)
        case .vazio:
            mensagem(
                titulo: "Nada por aqui ainda",
                texto: "Conclua seu primeiro treino para acompanhar sua evolução."
            )
        case .erro(let texto):
            VStack(spacing: Theme.Spacing.lg) {
                mensagem(titulo: "Não foi dessa vez", texto: texto)
                PrimaryButton(title: "Tentar de novo") { Task { await viewModel.carregar() } }
            }
            .padding(Theme.Spacing.lg)
        case .pronto(let resumo):
            pronto(resumo)
        }
    }

    private func mensagem(titulo: LocalizedStringKey, texto: String) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text(titulo)
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.text)
            Text(texto)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
                .multilineTextAlignment(.center)
        }
        .padding(Theme.Spacing.lg)
    }

    private func pronto(_ resumo: ResumoProgresso) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Text("Progresso")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.text)
                    .accessibilityAddTraits(.isHeader)

                WeekHighlightCard(
                    treinos: resumo.semanas.last?.treinos ?? 0,
                    anterior: resumo.semanas.dropLast().last?.treinos ?? 0,
                    totalTreinos: resumo.totalTreinos,
                    volumeTotalKg: resumo.volumeTotalKg
                )

                // Quem é free vê primeiro o que está liberado.
                if entitlementService.isPremium {
                    detalhes(resumo)
                    RecentWorkoutsCard(sessoes: resumo.recentes)
                } else {
                    RecentWorkoutsCard(sessoes: resumo.recentes)
                    detalhes(resumo)
                        .blur(radius: 7)
                        .accessibilityHidden(true)
                        .overlay { cadeado }
                        .requiresPremium(feature: .progressoDetalhado, entitlement: entitlementService)
                }
            }
            .padding(Theme.Spacing.lg)
        }
    }

    // MARK: Carga e semanas (premium)

    private func detalhes(_ resumo: ResumoProgresso) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            if let nome = viewModel.exercicioSelecionado,
               let evolucao = EvolucaoCarga(pontos: resumo.evolucao[nome] ?? []) {
                LoadProgressCard(
                    exercicios: resumo.exercicios,
                    antigos: resumo.exerciciosAntigos,
                    selecionado: $viewModel.exercicioSelecionado,
                    evolucao: evolucao
                )
            }
            WeeklyVolumeCard(semanas: resumo.semanas)
        }
    }

    private var cadeado: some View {
        Label("Desbloqueie com o Pulso Premium", systemImage: "lock.fill")
            .font(Theme.Typography.subheadline)
            .foregroundStyle(Theme.Colors.text)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.Colors.surfaceElevated, in: Capsule())
    }
}

#Preview("Premium") {
    ProgressoView(
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico()),
        entitlementService: MockEntitlementService.premium
    )
}

#Preview("Free, gráficos bloqueados") {
    ProgressoView(
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico()),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Vazio") {
    ProgressoView(
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}
