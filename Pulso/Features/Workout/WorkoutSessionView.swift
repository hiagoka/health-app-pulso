import SwiftUI

/// Tela do treino do dia: cronômetro, progresso, a série atual em destaque, o
/// que já foi feito, os próximos exercícios e o descanso no rodapé.
struct WorkoutSessionView: View {
    @State private var viewModel: WorkoutSessionViewModel
    @State private var exercicioParaTrocar: Exercicio?
    private let onPlanoAtualizado: (Plano) -> Void
    private let onConcluido: (Treino, SessaoTreino) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(AppContainer.self) private var container

    init(
        treino: Treino,
        repository: any WorkoutSessionRepository,
        onPlanoAtualizado: @escaping (Plano) -> Void = { _ in },
        onConcluido: @escaping (Treino, SessaoTreino) -> Void
    ) {
        _viewModel = State(initialValue: WorkoutSessionViewModel(treino: treino, repository: repository))
        self.onPlanoAtualizado = onPlanoAtualizado
        self.onConcluido = onConcluido
    }

    var body: some View {
        content
            .task { await viewModel.carregar() }
            .toolbar(.hidden)
            .sheet(item: $exercicioParaTrocar) { exercicio in
                ExerciseSwapView(
                    exercicio: exercicio,
                    planRepository: container.planRepository,
                    onboardingRepository: container.onboardingRepository
                ) { resultado in
                    viewModel.aplicarPlano(resultado.plano)
                    onPlanoAtualizado(resultado.plano)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.estado {
        case .carregando:
            ProgressView()
                .tint(Theme.Colors.primary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.Colors.background)
        case .erro(let mensagem):
            errorView(mensagem)
        case .pronto:
            sessionView
        }
    }

    private func errorView(_ mensagem: String) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Text(mensagem)
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
                .multilineTextAlignment(.center)
            Spacer()
            PrimaryButton(title: "Tentar de novo") {
                Task { await viewModel.carregar() }
            }
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
    }

    private var sessionView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                progresso
                if let atual = viewModel.exercicioAtual {
                    exercicioAtual(atual)
                } else {
                    tudoFeito
                }
                outrosExercicios
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.lg)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) { rodape }
        .background(Theme.Colors.background)
        .sensoryFeedback(.success, trigger: viewModel.seriesFeitas)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.Colors.surface, in: Circle())
                    .foregroundStyle(Theme.Colors.text)
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Sair do treino")
            .frame(maxWidth: .infinity, alignment: .leading)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(viewModel.elapsed(at: context.date).cronometroDisplay)
                    .font(Theme.Typography.title3)
                    .monospacedDigit()
                    .foregroundStyle(Theme.Colors.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityLabel("Tempo de treino")
            .layoutPriority(1)

            Group {
                // Com tudo feito, quem conclui é o botão do rodapé.
                if !viewModel.treinoConcluido {
                    Button(action: concluir) {
                        Text("Finalizar")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, Theme.Spacing.md)
                            .frame(height: 44)
                            .background(Theme.Colors.surface, in: Capsule())
                    }
                    .buttonStyle(PressableButtonStyle())
                } else {
                    Color.clear.frame(height: 44)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Colors.background)
    }

    private var progresso: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("\(viewModel.treino.foco) · \(viewModel.seriesFeitas) de \(viewModel.totalSeries) séries")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
            WorkoutPulse(status: viewModel.exercicios.map { viewModel.status(for: $0) })
        }
    }

    // MARK: Exercício atual

    private func exercicioAtual(_ exercicio: Exercicio) -> some View {
        let registros = viewModel.registros(for: exercicio)
        let numero = registros.count + 1
        return VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(spacing: Theme.Spacing.sm) {
                SetEntryCard(
                    exercicio: exercicio,
                    posicao: posicao(exercicio),
                    totalExercicios: viewModel.exercicios.count,
                    numero: numero
                ) { kg, reps, rpe in
                    Task {
                        await viewModel.logSerie(
                            exercicio: exercicio, numero: numero, cargaKg: kg, repeticoes: reps, rpe: rpe
                        )
                    }
                }
                // Cada série começa com um cartão novo.
                .id("\(exercicio.id)-\(numero)")

                // Só dá pra trocar antes da primeira série: depois, o histórico
                // do exercício ficaria pela metade.
                if registros.isEmpty { trocar(exercicio) }
            }

            if !registros.isEmpty {
                WorkoutSection(titulo: "SÉRIES FEITAS", itens: registros) { registro in
                    WorkoutRow(
                        marca: .feito,
                        titulo: "\(registro.cargaDisplay) × \(exercicio.feitoDisplay(registro))",
                        valor: registro.rpe.map { "RPE \($0)" }
                    )
                }
            }
        }
    }

    private func trocar(_ exercicio: Exercicio) -> some View {
        Button {
            exercicioParaTrocar = exercicio
        } label: {
            Label("Trocar exercício", systemImage: "arrow.triangle.2.circlepath")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.ai)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .requiresPremium(feature: .substituirExercicio, entitlement: container.entitlementService)
    }

    private var tudoFeito: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("TUDO FEITO")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.success)
            Text("Todas as séries registradas")
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.text)
            Text("Conclua o treino para ver o resumo.")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.successSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    // MARK: Outros exercícios

    @ViewBuilder
    private var outrosExercicios: some View {
        let pendentes = viewModel.exercicios.filter { viewModel.status(for: $0) == .pendente }
        let concluidos = viewModel.exercicios.filter { viewModel.status(for: $0) == .concluido }

        if !pendentes.isEmpty {
            WorkoutSection(titulo: "A SEGUIR", itens: pendentes) { exercicio in
                WorkoutRow(
                    marca: .numero(posicao(exercicio)),
                    titulo: exercicio.nome,
                    detalhe: exercicio.alvoDisplay,
                    valor: exercicio.cargaDisplay
                )
            }
        }
        if !concluidos.isEmpty {
            WorkoutSection(titulo: "CONCLUÍDOS", itens: concluidos) { exercicio in
                let registros = viewModel.registros(for: exercicio)
                WorkoutRow(
                    marca: .feito,
                    titulo: exercicio.nome,
                    detalhe: registros.seriesDisplay,
                    valor: registros.faixaCargaDisplay
                )
            }
        }
    }

    private func posicao(_ exercicio: Exercicio) -> Int {
        (viewModel.exercicios.firstIndex { $0.id == exercicio.id } ?? 0) + 1
    }

    // MARK: Rodapé

    @ViewBuilder
    private var rodape: some View {
        if let exercicio = viewModel.exercicioAtual {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                if let restante = viewModel.restRemaining(at: context.date) {
                    RestBar(
                        restante: restante,
                        total: viewModel.restTotal(for: exercicio),
                        onPular: { viewModel.pularDescanso() }
                    )
                }
            }
        } else {
            PrimaryButton(title: "Concluir treino", action: concluir)
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
                .background(Theme.Colors.background)
        }
    }

    private func concluir() {
        Task {
            if let sessao = await viewModel.concluirTreino() {
                onConcluido(viewModel.treino, sessao)
            }
        }
    }
}

#Preview("Em andamento") {
    WorkoutSessionView(
        treino: .exemplo,
        repository: MockWorkoutSessionRepository(active: .exemploEmAndamento),
        onConcluido: { _, _ in }
    )
    .environment(AppContainer.preview(plano: .exemplo, isPremium: true))
}

#Preview("Recém iniciado, premium") {
    WorkoutSessionView(
        treino: .exemplo,
        repository: MockWorkoutSessionRepository(),
        onConcluido: { _, _ in }
    )
    .environment(AppContainer.preview(plano: .exemplo, isPremium: true))
}

#Preview("Recém iniciado, free") {
    WorkoutSessionView(
        treino: .exemplo,
        repository: MockWorkoutSessionRepository(),
        onConcluido: { _, _ in }
    )
    .environment(AppContainer.preview(plano: .exemplo, isPremium: false))
}

#Preview("Peso do corpo") {
    WorkoutSessionView(
        treino: .exemploPesoDoCorpo,
        repository: MockWorkoutSessionRepository(),
        onConcluido: { _, _ in }
    )
    .environment(AppContainer.preview(plano: .exemplo, isPremium: true))
}

#Preview("Tudo feito") {
    WorkoutSessionView(
        treino: .exemplo,
        repository: MockWorkoutSessionRepository(active: .exemploTudoFeito),
        onConcluido: { _, _ in }
    )
    .environment(AppContainer.preview(plano: .exemplo, isPremium: true))
}
