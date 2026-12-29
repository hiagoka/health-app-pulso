import SwiftUI

/// Edita uma resposta do perfil com a mesma tela do onboarding. Só o botão
/// Salvar vale: voltar sem ele desiste da mudança.
struct ProfileAnswerEditor: View {
    let etapa: OnboardingStep
    /// Grava a resposta. Devolve o que mostrar se não der certo.
    let onSalvar: (OnboardingDraft) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var draft: OnboardingDraft
    @State private var salvando = false
    @State private var erro: String?
    private let original: OnboardingDraft

    init(etapa: OnboardingStep, draft: OnboardingDraft, onSalvar: @escaping (OnboardingDraft) async -> String?) {
        self.etapa = etapa
        self.onSalvar = onSalvar
        original = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        ScrollView { tela.padding(Theme.Spacing.lg) }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) { rodape }
            .background(Theme.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .onChange(of: draft) { erro = nil }
    }

    private var rodape: some View {
        VStack(spacing: Theme.Spacing.sm) {
            if let erro {
                Text(erro)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            PrimaryButton(title: "Salvar", action: salvar)
                .disabled(draft == original || salvando)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Colors.background)
    }

    private func salvar() {
        if let invalido = draft.validate(etapa) {
            erro = invalido.errorDescription
            return
        }
        salvando = true
        Task {
            erro = await onSalvar(draft)
            salvando = false
            if erro == nil { dismiss() }
        }
    }

    @ViewBuilder
    private var tela: some View {
        switch etapa {
        case .objetivo:
            StepObjetivoView(selected: draft.objetivo) { draft.objetivo = $0 }
        case .nivel:
            StepNivelView(selected: draft.nivel) { draft.nivel = $0 }
        case .diasDisponiveis:
            StepDiasView(selected: draft.diasDisponiveis) { draft.diasDisponiveis = $0 }
        case .equipamento:
            StepEquipamentoView(selected: draft.equipamento) { draft.alternar($0) }
        case .peso:
            StepPesoView(pesoKg: draft.pesoKg) { draft.pesoKg = $0 }
        case .dor:
            StepDorView(dor: draft.dor) { draft.dor = $0 }
        }
    }
}

#Preview {
    NavigationStack {
        ProfileAnswerEditor(etapa: .dor, draft: OnboardingDraft(dor: "Dor no ombro direito")) { _ in nil }
    }
}
