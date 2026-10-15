import Charts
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
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                Text("Progresso")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.text)

                HStack(spacing: Theme.Spacing.sm) {
                    stat("TREINOS", valor: "\(resumo.totalTreinos)", unidade: nil)
                    stat("VOLUME", valor: formatado(resumo.volumeTotalKg), unidade: "kg")
                }

                recentes(resumo.recentes)

                detalhes(resumo)
                    .blur(radius: entitlementService.isPremium ? 0 : 7)
                    .accessibilityHidden(!entitlementService.isPremium)
                    .overlay { if !entitlementService.isPremium { cadeado } }
                    .requiresPremium(feature: .progressoDetalhado, entitlement: entitlementService)
            }
            .padding(Theme.Spacing.lg)
        }
    }

    private func stat(_ rotulo: String, valor: String, unidade: String?) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(rotulo)
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                Text(valor)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.text)
                if let unidade {
                    Text(unidade)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    // MARK: Histórico recente (grátis)

    private func recentes(_ sessoes: [SessaoRecente]) -> some View {
        card("ÚLTIMAS SESSÕES") {
            VStack(spacing: Theme.Spacing.md) {
                ForEach(sessoes) { sessao in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sessao.foco)
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.Colors.text)
                            Text(sessao.concluidaEm, format: .dateTime.day().month(.abbreviated))
                                .font(Theme.Typography.subheadline)
                                .foregroundStyle(Theme.Colors.textMuted)
                        }
                        Spacer()
                        Text("\(Int(sessao.duracao / 60)) min · \(formatado(sessao.volumeKg)) kg · \(sessao.series) séries")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
        }
    }

    // MARK: Gráficos e recordes (premium)

    private func detalhes(_ resumo: ResumoProgresso) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            card("VOLUME POR SEMANA (KG)") {
                Chart(resumo.semanas) { semana in
                    BarMark(
                        x: .value("Semana", semana.inicioSemana, unit: .weekOfYear),
                        y: .value("Volume (kg)", semana.volumeKg)
                    )
                    .foregroundStyle(Theme.Colors.primary)
                }
                .frame(height: 160)
                .accessibilityLabel("Gráfico de volume por semana")
            }

            card("TREINOS POR SEMANA") {
                Chart(resumo.semanas) { semana in
                    BarMark(
                        x: .value("Semana", semana.inicioSemana, unit: .weekOfYear),
                        y: .value("Treinos", semana.treinos)
                    )
                    .foregroundStyle(Theme.Colors.ai)
                }
                .chartYAxis { AxisMarks(values: .stride(by: 1)) }
                .frame(height: 120)
                .accessibilityLabel("Gráfico de treinos por semana")
            }

            if !resumo.recordes.isEmpty {
                card("RECORDES") {
                    VStack(spacing: Theme.Spacing.md) {
                        ForEach(resumo.recordes) { recorde in
                            HStack {
                                Text(recorde.exercicio)
                                    .font(Theme.Typography.body)
                                    .foregroundStyle(Theme.Colors.text)
                                Spacer()
                                Text("\(formatado(recorde.cargaKg)) kg × \(recorde.repeticoes)")
                                    .font(Theme.Typography.subheadline)
                                    .foregroundStyle(Theme.Colors.energy)
                            }
                        }
                    }
                }
            }

            evolucao(resumo)
        }
    }

    @ViewBuilder
    private func evolucao(_ resumo: ResumoProgresso) -> some View {
        if !resumo.exercicios.isEmpty {
            card("EVOLUÇÃO DE CARGA") {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Picker("Exercício", selection: $viewModel.exercicioSelecionado) {
                        ForEach(resumo.exercicios, id: \.self) { nome in
                            Text(nome).tag(Optional(nome))
                        }
                    }
                    .tint(Theme.Colors.primaryText)

                    let pontos = viewModel.exercicioSelecionado.flatMap { resumo.evolucao[$0] } ?? []
                    Chart(pontos) { ponto in
                        LineMark(
                            x: .value("Data", ponto.data),
                            y: .value("Carga (kg)", ponto.cargaMaximaKg)
                        )
                        .foregroundStyle(Theme.Colors.primary)
                        PointMark(
                            x: .value("Data", ponto.data),
                            y: .value("Carga (kg)", ponto.cargaMaximaKg)
                        )
                        .foregroundStyle(Theme.Colors.primary)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 160)
                    .accessibilityLabel("Gráfico de evolução de carga")
                }
            }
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

    private func card<Content: View>(_ titulo: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text(titulo)
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.primaryText)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func formatado(_ valor: Double) -> String {
        valor.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(valor)) : String(format: "%.1f", valor)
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
