import SwiftUI

/// Sheet da troca de exercício: o usuário pode dizer o motivo, a IA traz
/// algumas opções com o equipamento que ele tem, e ele toca na que quer. Só é
/// aberta por quem é premium (o gating fica no botão que a abre).
struct ExerciseSwapView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ExerciseSwapViewModel
    private let onTrocado: (TrocaExercicioResultado) -> Void

    init(
        exercicio: Exercicio,
        planRepository: any PlanRepository,
        onboardingRepository: any OnboardingRepository,
        onTrocado: @escaping (TrocaExercicioResultado) -> Void
    ) {
        _viewModel = State(initialValue: ExerciseSwapViewModel(
            exercicio: exercicio, planRepository: planRepository, onboardingRepository: onboardingRepository
        ))
        self.onTrocado = onTrocado
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                cabecalho
                if viewModel.opcoes.isEmpty { motivoEditor } else { listaDeOpcoes }
            }
            .padding(Theme.Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { rodape }
        .background(Theme.Colors.background)
        .animation(.smooth, value: viewModel.opcoes)
        .onChange(of: viewModel.estado) { _, estado in
            if case .trocado(let resultado) = estado {
                onTrocado(resultado)
                dismiss()
            }
        }
    }

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(viewModel.opcoes.isEmpty ? "Trocar exercício" : "Escolha um")
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.text)
            Text(viewModel.opcoes.isEmpty
                ? "A IA traz opções para \(viewModel.exercicio.nome), com o equipamento que você tem. Você escolhe."
                : "No lugar de \(viewModel.exercicio.nome).")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
    }

    private var listaDeOpcoes: some View {
        VStack(spacing: Theme.Spacing.sm) {
            ForEach(viewModel.opcoes) { opcao in
                Button {
                    Task { await viewModel.escolher(opcao) }
                } label: {
                    ExerciseSwapOptionRow(opcao: opcao)
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .disabled(viewModel.ocupado)
        .opacity(viewModel.ocupado ? 0.5 : 1)
    }

    private var rodape: some View {
        VStack(spacing: Theme.Spacing.sm) {
            if case .erro(let mensagem) = viewModel.estado {
                Text(mensagem)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if viewModel.estado == .buscando {
                HStack(spacing: Theme.Spacing.sm) {
                    ProgressView()
                        .tint(Theme.Colors.ai)
                    Text("Procurando opções…")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                .frame(maxWidth: .infinity)
            }
            PrimaryButton(
                title: viewModel.opcoes.isEmpty ? "Ver opções" : "Ver outras",
                variant: viewModel.opcoes.isEmpty ? .primary : .secondary
            ) {
                Task { await viewModel.buscar() }
            }
            .disabled(viewModel.ocupado)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Colors.background)
    }

    private var motivoEditor: some View {
        VStack(alignment: .trailing, spacing: Theme.Spacing.xs) {
            TextEditor(text: $viewModel.motivo)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.text)
                .scrollContentBackground(.hidden)
                .padding(Theme.Spacing.sm)
                .frame(height: 110)
                .cardBackground(radius: Theme.Radius.lg)
                .overlay(alignment: .topLeading) {
                    if viewModel.motivo.isEmpty {
                        Text("Opcional. Ex.: sinto dor no ombro")
                            .font(Theme.Typography.subtitle)
                            .foregroundStyle(Theme.Colors.textFaint)
                            .padding(Theme.Spacing.md)
                            .allowsHitTesting(false)
                    }
                }
                .disabled(viewModel.ocupado)
                .accessibilityLabel("Motivo da troca")
                .onChange(of: viewModel.motivo) { _, texto in
                    if texto.count > ExerciseSwapViewModel.limiteMotivo {
                        viewModel.motivo = String(texto.prefix(ExerciseSwapViewModel.limiteMotivo))
                    }
                }
            Text("\(viewModel.caracteresRestantes) caracteres restantes")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textFaint)
        }
    }
}

#Preview("Ocioso") {
    ExerciseSwapView(
        exercicio: Plano.exemplo.treinos[0].exercicios[0],
        planRepository: MockPlanRepository(stored: .exemplo),
        onboardingRepository: MockOnboardingRepository(
            stored: OnboardingData(objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres])
        ),
        onTrocado: { _ in }
    )
}

#Preview("Erro") {
    let repository = MockPlanRepository(stored: .exemplo)
    repository.alternativasError = TrocaExercicioErro.semAlternativa
    return ExerciseSwapView(
        exercicio: Plano.exemplo.treinos[0].exercicios[0],
        planRepository: repository,
        onboardingRepository: MockOnboardingRepository(
            stored: OnboardingData(objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres])
        ),
        onTrocado: { _ in }
    )
}
