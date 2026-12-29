import SwiftUI

/// Tela de loading da geração do plano, seguida da semana 1 no sucesso, ou
/// do erro amigável com "Tentar de novo".
struct PlanGenerationView: View {
    @State private var viewModel: PlanGenerationViewModel
    private let planRepository: any PlanRepository
    private let workoutRepository: any WorkoutSessionRepository
    private let entitlementService: any EntitlementService

    @State private var showPaywall = false

    init(
        onboarding: OnboardingData,
        repository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        entitlementService: any EntitlementService
    ) {
        _viewModel = State(
            initialValue: PlanGenerationViewModel(onboarding: onboarding, repository: repository)
        )
        self.planRepository = repository
        self.workoutRepository = workoutRepository
        self.entitlementService = entitlementService
    }

    var body: some View {
        content
            .task { await gerar() }
            .sheet(isPresented: $showPaywall) {
                PaywallSheetView { showPaywall = false }
            }
    }

    /// RootView só mostra esta tela quando ainda não existe plano em cache, ou
    /// seja, um sucesso aqui é sempre a primeira geração. Quem fica com o plano
    /// reserva não vê o paywall: a IA acabou de falhar para essa pessoa.
    private func gerar() async {
        await viewModel.gerar()
        if case .sucesso = viewModel.estado, !entitlementService.isPremium {
            showPaywall = true
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.estado {
        case .carregando:
            loadingView
        case .sucesso(let plano):
            MainTabView(
                plano: plano,
                planRepository: planRepository,
                workoutRepository: workoutRepository,
                entitlementService: entitlementService
            )
        case .reserva:
            reservaView
        case .anterior(let plano):
            anteriorView(plano)
        case .erro(let mensagem):
            errorView(mensagem)
        }
    }

    private var loadingView: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
                .tint(Theme.Colors.primary)
            Text("Montando seu plano…")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
    }

    private var reservaView: some View {
        mensagemView(
            titulo: "Seu plano personalizado não saiu",
            texto: viewModel.temDor
                ? Text("A IA não respondeu como esperado. Tente de novo: o plano básico não considera a dor que você contou e pode forçar esse lugar.")
                : Text("A IA não respondeu como esperado. Tente de novo, ou comece com um plano básico de 3 dias, só com o peso do corpo, que não considera suas respostas.")
        ) {
            if viewModel.falhaAoSalvarReserva {
                Text("Não foi possível salvar o plano básico. Toque nele para tentar de novo.")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .multilineTextAlignment(.center)
            }
            PrimaryButton(title: "Tentar com a IA de novo") {
                Task { await gerar() }
            }
            PrimaryButton(title: "Usar plano básico", variant: .secondary) {
                Task { await viewModel.usarReserva() }
            }
        }
    }

    private func anteriorView(_ plano: Plano) -> some View {
        let isPremium = entitlementService.isPremium
        let objetivo = plano.objetivo.displayName.lowercased()
        let dias = plano.treinos.count == 1
            ? String(localized: "1 dia por semana")
            : String(localized: "\(plano.treinos.count) dias por semana")
        let resumo = Text("Este é o plano que você gerou antes: \(objetivo), \(dias). Ele não segue as respostas que você deu agora.")
        let dor = viewModel.temDor ? Text(" Pode forçar o lugar que dói.") : Text(verbatim: "")
        let proximo = isPremium
            ? Text("Com o Premium, você já pode gerar um novo.")
            : Text("Para gerar um novo, assine o Premium.")
        return mensagemView(titulo: "Você já tem um plano", texto: Text("\(resumo)\(dor)\n\n\(proximo)")) {
            if isPremium {
                PrimaryButton(title: "Gerar plano novo") {
                    Task { await gerar() }
                }
            } else {
                PrimaryButton(title: "Conhecer o Premium") { showPaywall = true }
            }
            PrimaryButton(title: "Continuar com este plano", variant: .secondary) {
                viewModel.continuarComAnterior()
            }
        }
    }

    private func errorView(_ mensagem: String) -> some View {
        mensagemView(titulo: "Não foi dessa vez", texto: Text(mensagem)) {
            PrimaryButton(title: "Tentar de novo") {
                Task { await gerar() }
            }
        }
    }

    /// Mensagem no meio da tela e botões no fim. Rola quando a letra grande
    /// não deixa tudo caber.
    private func mensagemView(
        titulo: LocalizedStringKey, texto: Text, @ViewBuilder botoes: () -> some View
    ) -> some View {
        let botoes = VStack(spacing: Theme.Spacing.sm, content: botoes)
        return GeometryReader { geometry in
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    Spacer(minLength: 0)
                    VStack(spacing: Theme.Spacing.sm) {
                        Text(titulo)
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.Colors.text)
                            .accessibilityAddTraits(.isHeader)
                            // Acima disso, "personalizado" quebra no meio.
                            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        texto
                            .font(Theme.Typography.subtitle)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                    .multilineTextAlignment(.center)
                    Spacer(minLength: 0)
                    botoes
                }
                .padding(Theme.Spacing.lg)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Theme.Colors.background)
    }
}

#Preview("Carregando") {
    PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres]),
        repository: MockPlanRepository(),
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Erro") {
    let repository = MockPlanRepository()
    repository.generateResult = PlanoErro.semConexao
    return PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres]),
        repository: repository,
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Plano anterior") {
    let repository = MockPlanRepository(stored: .exemplo)
    repository.planoAnterior = true
    return PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 5, equipamento: [.halteres]),
        repository: repository,
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Plano reserva") {
    let repository = MockPlanRepository()
    repository.planoReserva = .exemplo
    return PlanGenerationView(
        onboarding: OnboardingData(objetivo: .forca, nivel: .avancado, diasDisponiveis: 3, equipamento: [.halteres]),
        repository: repository,
        workoutRepository: MockWorkoutSessionRepository(),
        entitlementService: MockEntitlementService.free
    )
}
