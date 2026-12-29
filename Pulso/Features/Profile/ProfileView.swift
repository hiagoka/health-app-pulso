import SwiftUI

/// Sheet com as respostas do usuário. Foco e dias mudam ali mesmo; as outras
/// abrem a tela do onboarding.
struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: ProfileViewModel
    @State private var path: [OnboardingStep] = []
    private let entitlementService: any EntitlementService
    private let onPlano: (Plano) -> Void

    init(
        viewModel: ProfileViewModel,
        entitlementService: any EntitlementService,
        onPlano: @escaping (Plano) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.entitlementService = entitlementService
        self.onPlano = onPlano
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch viewModel.estado {
                case .editando: respostas
                case .montando: montando
                case .proposta(let novo):
                    NewPlanProposalView(novo: novo, temPausados: !viewModel.plano.pausados.isEmpty, temDor: viewModel.draft.dor != nil, erro: viewModel.erro) {
                        Task {
                            guard let plano = await viewModel.aceitar() else { return }
                            onPlano(plano)
                            dismiss()
                        }
                    } onRecusar: {
                        viewModel.recusar()
                    }
                }
            }
            .background(Theme.Colors.background)
            .animation(.smooth, value: viewModel.estado)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: OnboardingStep.self) { etapa in
                ScrollView { editor(etapa).padding(Theme.Spacing.lg) }
                    .scrollDismissesKeyboard(.interactively)
                    .background(Theme.Colors.background)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar(.visible, for: .navigationBar)
            }
        }
        .task { await viewModel.carregar() }
    }

    private var respostas: some View {
        let draft = viewModel.draft
        return VStack(spacing: Theme.Spacing.md) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    cabecalho
                        .padding(.bottom, Theme.Spacing.md)
                    ProfileFocusCard(foco: draft.objetivo) { valor in viewModel.mudar { $0.objetivo = valor } }
                        .entrance(1)
                    ProfileDaysCard(dias: draft.diasDisponiveis) { valor in viewModel.mudar { $0.diasDisponiveis = valor } }
                        .entrance(2)
                    ladoALado {
                        ProfileTile(rotulo: "Peso", valor: OnboardingDraft.pesoDisplayName(draft.pesoKg)) {
                            path.append(.peso)
                        } detalhe: {
                            Image(systemName: "scalemass.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(Theme.Colors.primary)
                                .frame(height: 30, alignment: .bottom)
                        }
                        ProfileTile(rotulo: "Nível", valor: draft.nivel?.displayName ?? Self.semResposta) {
                            path.append(.nivel)
                        } detalhe: {
                            LevelBars(nivel: draft.nivel)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .entrance(3)
                    ProfileRow(rotulo: "Equipamento", texto: equipamento) { path.append(.equipamento) }
                        .entrance(4)
                    ProfileRow(rotulo: "Dor ou lesão", texto: OnboardingDraft.dorDisplayName(draft.dor)) { path.append(.dor) }
                        .entrance(5)
                }
                // Margem dentro da rolagem, para a sombra dos cartões caber.
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.lg)
            }
            .padding(.horizontal, -Theme.Spacing.lg)
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            if let erro = viewModel.erro {
                Text(erro)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            botoes
        }
        .padding([.horizontal, .top], Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.sm)
        .animation(.smooth, value: viewModel.planoFicouVelho)
        .animation(.smooth, value: viewModel.mudou)
    }

    private var cabecalho: some View {
        HStack {
            Text("Seu perfil")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.text)
                    .frame(width: 44, height: 44)
                    .background(Theme.Colors.surface, in: Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Fechar")
        }
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var ladoALado: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Spacing.sm))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.sm))
    }

    private var equipamento: String {
        let itens = viewModel.draft.equipamento
        return itens.isEmpty ? Self.semResposta : itens.map(\.displayName).joined(separator: ", ")
    }

    private static let semResposta = String(localized: "Não informado")

    private var aviso: String? {
        if viewModel.planoFicouVelho {
            return String(localized: "Seu plano atual não muda sozinho.")
        }
        return viewModel.mudou
            ? String(localized: "O peso só entra nas cargas de um plano novo.")
            : nil
    }

    /// O principal é o que faz a mudança valer: um plano novo, ou só salvar
    /// quando foi só o peso.
    @ViewBuilder
    private var botoes: some View {
        if viewModel.planoFicouVelho || viewModel.mudou {
            VStack(spacing: Theme.Spacing.sm) {
                if let aviso {
                    Text(aviso)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                if viewModel.planoFicouVelho {
                    montarBotao(.primary)
                    if viewModel.mudou { salvarBotao(.secondary) }
                } else {
                    salvarBotao(.primary)
                    montarBotao(.secondary)
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func montarBotao(_ variante: PrimaryButton.Variant) -> some View {
        PrimaryButton(title: "Montar plano novo", variant: variante, systemImage: "sparkles") {
            Task { await viewModel.montarPlano() }
        }
        .requiresPremium(feature: .gerarNovoPlano, entitlement: entitlementService)
    }

    private func salvarBotao(_ variante: PrimaryButton.Variant) -> some View {
        PrimaryButton(title: viewModel.planoFicouVelho ? "Salvar sem mudar o plano" : "Salvar", variant: variante) {
            Task { if await viewModel.salvar() { dismiss() } }
        }
    }

    private var montando: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
                .tint(Theme.Colors.primary)
            Text("Montando seu plano…")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// As mesmas telas do onboarding. Nas de escolha única, tocar já volta.
    @ViewBuilder
    private func editor(_ etapa: OnboardingStep) -> some View {
        let draft = viewModel.draft
        switch etapa {
        case .objetivo:
            StepObjetivoView(selected: draft.objetivo) { valor in escolher { $0.objetivo = valor } }
        case .nivel:
            StepNivelView(selected: draft.nivel) { valor in escolher { $0.nivel = valor } }
        case .diasDisponiveis:
            StepDiasView(selected: draft.diasDisponiveis) { valor in escolher { $0.diasDisponiveis = valor } }
        case .equipamento:
            StepEquipamentoView(selected: draft.equipamento) { item in viewModel.mudar { $0.alternar(item) } }
        case .peso:
            StepPesoView(pesoKg: draft.pesoKg) { valor in viewModel.mudar { $0.pesoKg = valor } }
        case .dor:
            StepDorView(dor: draft.dor) { valor in viewModel.mudar { $0.dor = valor } }
        }
    }

    private func escolher(_ mudanca: (inout OnboardingDraft) -> Void) {
        viewModel.mudar(mudanca)
        path.removeAll()
    }
}

#Preview {
    let planos = MockPlanRepository(stored: .exemplo)
    planos.planoNovo = .exemplo
    return ProfileView(
        viewModel: ProfileViewModel(
            plano: .exemplo,
            onboardingRepository: MockOnboardingRepository(stored: OnboardingData(
                objetivo: .perdaPeso, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres], pesoKg: 82.5
            )),
            planRepository: planos,
            workoutRepository: MockWorkoutSessionRepository()
        ),
        entitlementService: MockEntitlementService.premium,
        onPlano: { _ in }
    )
}
