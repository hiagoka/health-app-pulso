import SwiftUI

/// Sheet com as respostas do usuário: foco, peso, nível, dias e equipamento.
struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ProfileViewModel
    @State private var path: [OnboardingStep] = []
    private let entitlementService: any EntitlementService
    private let onPlano: (Plano) -> Void

    private static let ordem: [OnboardingStep] = [.objetivo, .peso, .nivel, .diasDisponiveis, .equipamento]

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
                    NewPlanProposalView(novo: novo, temPausados: !viewModel.plano.pausados.isEmpty, erro: viewModel.erro) {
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
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                        .tint(Theme.Colors.primaryText)
                }
            }
            .navigationDestination(for: OnboardingStep.self) { etapa in
                ScrollView { editor(etapa).padding(Theme.Spacing.lg) }
                    .scrollDismissesKeyboard(.interactively)
                    .background(Theme.Colors.background)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .task { await viewModel.carregar() }
    }

    private var respostas: some View {
        VStack(spacing: Theme.Spacing.lg) {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    Text("Seu perfil")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                        ForEach(Self.ordem, id: \.self) { etapa in
                            if etapa != Self.ordem.first {
                                Rectangle()
                                    .fill(Theme.Colors.border)
                                    .frame(height: 1)
                                    .padding(.horizontal, Theme.Spacing.md)
                            }
                            linha(etapa)
                        }
                    }
                    .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
                    if let aviso {
                        Text(aviso)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)

            if let erro = viewModel.erro {
                Text(erro)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            botoes
        }
        .padding(Theme.Spacing.lg)
    }

    private var aviso: String? {
        if viewModel.planoFicouVelho {
            return String(localized: "Seu plano atual foi feito para outras respostas. Monte um novo para ele acompanhar a mudança.")
        }
        return viewModel.mudou
            ? String(localized: "O peso só entra nas cargas de um plano novo. As do seu plano atual já seguem os seus treinos.")
            : nil
    }

    /// O principal é o que faz a mudança valer: um plano novo, ou só salvar
    /// quando foi só o peso.
    @ViewBuilder
    private var botoes: some View {
        if viewModel.planoFicouVelho || viewModel.mudou {
            VStack(spacing: Theme.Spacing.sm) {
                if viewModel.planoFicouVelho {
                    montarBotao(.primary)
                    if viewModel.mudou { salvarBotao(.secondary) }
                } else {
                    salvarBotao(.primary)
                    montarBotao(.secondary)
                }
            }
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

    private func linha(_ etapa: OnboardingStep) -> some View {
        NavigationLink(value: etapa) {
            HStack(spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(nome(etapa))
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                    Text(valor(etapa))
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(Theme.Spacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
    }

    private func nome(_ etapa: OnboardingStep) -> LocalizedStringKey {
        switch etapa {
        case .objetivo: "Foco"
        case .peso: "Peso"
        case .nivel: "Nível"
        case .diasDisponiveis: "Dias por semana"
        case .equipamento: "Equipamento"
        }
    }

    private func valor(_ etapa: OnboardingStep) -> String {
        let draft = viewModel.draft
        let texto: String? = switch etapa {
        case .objetivo: draft.objetivo?.displayName
        case .peso: OnboardingDraft.pesoDisplayName(draft.pesoKg)
        case .nivel: draft.nivel?.displayName
        case .diasDisponiveis: draft.diasDisponiveis.map(OnboardingDraft.diasDisplayName)
        case .equipamento:
            draft.equipamento.isEmpty ? nil : draft.equipamento.map(\.displayName).joined(separator: ", ")
        }
        return texto ?? String(localized: "Não informado")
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
