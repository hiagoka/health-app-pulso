import SwiftUI

/// Sheet do ajuste semanal: abre já pedindo a proposta à IA, mostra o que
/// mudaria e deixa o usuário aceitar ou não. Só é aberta por quem é premium
/// (o gating fica no botão que a abre, em `PlanFlowView`).
struct PlanAdjustmentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PlanAdjustmentViewModel
    @State private var comentando = false
    @FocusState private var escrevendo: Bool
    private let onAjustado: (Plano) -> Void

    init(
        plano: Plano,
        planRepository: any PlanRepository,
        workoutRepository: any WorkoutSessionRepository,
        onAjustado: @escaping (Plano) -> Void
    ) {
        _viewModel = State(initialValue: PlanAdjustmentViewModel(
            plano: plano, planRepository: planRepository, workoutRepository: workoutRepository
        ))
        self.onAjustado = onAjustado
    }

    var body: some View {
        Group {
            if viewModel.estado == .ajustando { espera } else { resposta }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.background)
        .animation(.smooth, value: viewModel.estado)
        .animation(.smooth, value: comentando)
        .presentationDragIndicator(.visible)
        .task { await viewModel.ajustar() }
        .onChange(of: viewModel.estado) { _, estado in
            if case .aplicado(let novo) = estado {
                onAjustado(novo)
                dismiss()
            }
        }
    }

    // MARK: Espera

    private var espera: some View {
        VStack(spacing: Theme.Spacing.lg) {
            ZStack {
                PulseLine(beats: 1)
                    .stroke(
                        Theme.Colors.border,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                    )
                PulseTrace(color: Theme.Colors.primary, lineWidth: 3)
            }
            .frame(height: 90)
            .accessibilityHidden(true)
            Text("Olhando seus treinos")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .padding(Theme.Spacing.xl)
    }

    // MARK: Resposta

    private var resposta: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text(titulo)
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(texto)
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                .fixedSize(horizontal: false, vertical: true)

                if case .proposta(_, let mudancas) = viewModel.estado { lista(mudancas) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Theme.Spacing.sm) {
                if comentando { comentario } else { acoes }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.Colors.background)
        }
    }

    private var titulo: String {
        switch viewModel.estado {
        case .proposta(_, let mudancas): AdjustmentVoice.proposta(ajustes: mudancas.count)
        case .semMudancas: String(localized: "Nada para mudar")
        case .semTreinos: String(localized: "Treine primeiro")
        case .erro: String(localized: "Não foi dessa vez")
        case .ajustando, .aplicado: ""
        }
    }

    private var texto: String {
        switch viewModel.estado {
        case .proposta: viewModel.origem
        case .semMudancas: String(localized: "Seu plano está no ponto. É só continuar.")
        case .semTreinos: String(localized: "Feche um treino e a IA acerta as cargas a partir dele.")
        case .erro(let mensagem): mensagem
        case .ajustando, .aplicado: ""
        }
    }

    private func lista(_ mudancas: [MudancaExercicio]) -> some View {
        VStack(spacing: 0) {
            ForEach(mudancas) { mudanca in
                AdjustmentRow(mudanca: mudanca)
            }
        }
    }

    // MARK: Ações

    @ViewBuilder
    private var acoes: some View {
        switch viewModel.estado {
        case .proposta:
            PrimaryButton(title: "Usar este plano") { Task { await viewModel.aceitar() } }
            HStack {
                discreto("Manter como está") { dismiss() }
                discreto("Dizer algo à IA", action: comentar)
            }
        case .erro:
            PrimaryButton(title: "Tentar de novo") { Task { await viewModel.ajustar() } }
            discreto("Fechar") { dismiss() }
        case .semMudancas, .semTreinos:
            PrimaryButton(title: "Fechar") { dismiss() }
            discreto("Dizer algo à IA", action: comentar)
        case .ajustando, .aplicado:
            EmptyView()
        }
    }

    private func discreto(_ titulo: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(titulo)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func comentar() {
        comentando = true
        escrevendo = true
    }

    @ViewBuilder
    private var comentario: some View {
        TextField(
            "Comentário para a IA",
            text: $viewModel.feedback,
            prompt: Text("Ex.: o supino está leve, senti o ombro")
                .foregroundStyle(Theme.Colors.textMuted),
            axis: .vertical
        )
        .lineLimit(1...4)
        .font(Theme.Typography.subtitle)
        .foregroundStyle(Theme.Colors.text)
        .tint(Theme.Colors.primary)
        .focused($escrevendo)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.md))
        .onChange(of: viewModel.feedback) { _, texto in
            if texto.count > PlanAdjustmentViewModel.limiteFeedback {
                viewModel.feedback = String(texto.prefix(PlanAdjustmentViewModel.limiteFeedback))
            }
        }
        PrimaryButton(title: "Ajustar com isso") {
            escrevendo = false
            comentando = false
            Task { await viewModel.ajustar() }
        }
        .disabled(viewModel.feedback.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        discreto("Cancelar") {
            viewModel.feedback = ""
            escrevendo = false
            comentando = false
        }
    }
}

#Preview("Proposta") {
    var novo = Plano.exemplo
    novo.treinos[0].exercicios[0].cargaAlvoKg = 42.5
    novo.treinos[1].exercicios[0].nome = "Remada baixa"
    novo.treinos[2].exercicios[0].cargaAlvoKg = 57
    let repository = MockPlanRepository(stored: .exemplo)
    repository.adjustResultado = AjustePlanoResultado(plano: novo, ajustado: true)
    return PlanAdjustmentView(
        plano: .exemplo,
        planRepository: repository,
        workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico()),
        onAjustado: { _ in }
    )
}

#Preview("Sem treinos") {
    PlanAdjustmentView(
        plano: .exemplo,
        planRepository: MockPlanRepository(stored: .exemplo),
        workoutRepository: MockWorkoutSessionRepository(),
        onAjustado: { _ in }
    )
}

#Preview("Erro") {
    let repository = MockPlanRepository(stored: .exemplo)
    repository.adjustError = AjusteErro.semConexao
    return PlanAdjustmentView(
        plano: .exemplo,
        planRepository: repository,
        workoutRepository: MockWorkoutSessionRepository(concluidas: SessaoTreino.exemploHistorico()),
        onAjustado: { _ in }
    )
}
