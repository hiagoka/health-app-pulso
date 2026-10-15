import SwiftUI

/// Sheet da troca de exercício: o usuário pode dizer o motivo e a IA sugere
/// uma alternativa para o mesmo grupo muscular, com o equipamento que ele
/// tem. Só é aberta por quem é premium (o gating fica no botão que a abre).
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
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Trocar exercício")
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.text)
                Text("A IA sugere uma alternativa para \(viewModel.exercicio.nome), do mesmo grupo muscular e com o equipamento que você tem.")
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }

            motivoEditor

            if case .erro(let mensagem) = viewModel.estado {
                Text(mensagem)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.danger)
            }

            Spacer(minLength: 0)

            if viewModel.estaTrocando {
                HStack(spacing: Theme.Spacing.sm) {
                    ProgressView()
                        .tint(Theme.Colors.ai)
                    Text("Procurando uma alternativa…")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                .frame(maxWidth: .infinity)
            }

            PrimaryButton(title: "Sugerir alternativa") {
                Task { await viewModel.trocar() }
            }
            .disabled(viewModel.estaTrocando)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
        .onChange(of: viewModel.estado) { _, estado in
            if case .trocado(let resultado) = estado {
                onTrocado(resultado)
                dismiss()
            }
        }
    }

    private var motivoEditor: some View {
        VStack(alignment: .trailing, spacing: Theme.Spacing.xs) {
            TextEditor(text: $viewModel.motivo)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.text)
                .scrollContentBackground(.hidden)
                .padding(Theme.Spacing.sm)
                .frame(height: 110)
                .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
                .overlay(alignment: .topLeading) {
                    if viewModel.motivo.isEmpty {
                        Text("Opcional. Ex.: sinto dor no ombro")
                            .font(Theme.Typography.subtitle)
                            .foregroundStyle(Theme.Colors.textFaint)
                            .padding(Theme.Spacing.md)
                            .allowsHitTesting(false)
                    }
                }
                .disabled(viewModel.estaTrocando)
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
    repository.substituirError = TrocaExercicioErro.semAlternativa
    return ExerciseSwapView(
        exercicio: Plano.exemplo.treinos[0].exercicios[0],
        planRepository: repository,
        onboardingRepository: MockOnboardingRepository(
            stored: OnboardingData(objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 3, equipamento: [.halteres])
        ),
        onTrocado: { _ in }
    )
}
