import SwiftUI

/// Tela do treino do dia: cronômetro, progresso e a série atual em
/// destaque. O resto do treino fica recolhido, e o descanso ocupa o
/// lugar da série.
struct WorkoutSessionView: View {
    @State private var viewModel: WorkoutSessionViewModel
    @State private var exercicioParaTrocar: Exercicio?
    @State private var avisandoQueJaComecou = false
    @State private var mostrandoDetalhes = false
    @State private var descansosTerminados = 0
    private let onPlanoAtualizado: (Plano) -> Void
    private let onConcluido: (Treino, SessaoTreino) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
            .task {
                viewModel.restNotifier = container.restNotifier
                viewModel.planRepository = container.planRepository
                viewModel.onboardingRepository = container.onboardingRepository
                await viewModel.carregar()
            }
            .onChange(of: scenePhase) { _, fase in
                if fase == .active { container.restNotifier.limparEntregues() }
            }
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
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        frase(atual)
                        if let terminaEm = viewModel.restEndsAt {
                            descanso(atual, terminaEm: terminaEm)
                                .transition(troca)
                        } else {
                            exercicioAtual(atual)
                                .transition(troca)
                        }
                    }
                    detalhes(atual)
                } else {
                    VStack(spacing: Theme.Spacing.md) {
                        tudoFeito
                        // A última série não tem descanso, então pergunta aqui.
                        esforco
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.lg)
            .animation(.snappy, value: viewModel.restEndsAt)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) { rodape }
        .background(Theme.Colors.background)
        .sensoryFeedback(.success, trigger: viewModel.seriesFeitas)
        .sensoryFeedback(.impact(weight: .heavy), trigger: descansosTerminados)
        .task(id: viewModel.restEndsAt) { await esperarDescanso() }
    }

    private var troca: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.94).combined(with: .opacity)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Button {
                viewModel.sair()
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
                    .accessibilityLabel("Tempo de treino")
                    .accessibilityValue(viewModel.elapsed(at: context.date).cronometroDisplay)
            }
            .layoutPriority(1)

            Group {
                // Sem nenhuma série não há o que finalizar, e com tudo feito
                // quem conclui é o botão do rodapé.
                if viewModel.seriesFeitas > 0, !viewModel.treinoConcluido {
                    Button(action: concluir) {
                        Text("Finalizar")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(height: 44)
                            .contentShape(Rectangle())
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
        // Três itens numa linha: acima disso, "Finalizar" não cabe.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var progresso: some View {
        WorkoutPulse(
            fracoes: viewModel.exercicios.map { exercicio in
                Double(viewModel.registros(for: exercicio).count) / Double(max(exercicio.series, 1))
            },
            descansando: viewModel.restEndsAt != nil
        )
            .accessibilityElement()
            .accessibilityHidden(false)
            .accessibilityLabel("\(viewModel.seriesFeitas) de \(viewModel.totalSeries) séries feitas")
    }

    // MARK: Exercício atual

    private func exercicioAtual(_ exercicio: Exercicio) -> some View {
        let registros = viewModel.registros(for: exercicio)
        let numero = registros.count + 1
        return SetEntryCard(
            exercicio: exercicio, numero: numero, anterior: registros.last,
            cargaAceita: viewModel.cargaAceita(for: exercicio, numero: numero)
        ) { kg, reps in
            Task {
                await viewModel.logSerie(
                    exercicio: exercicio, numero: numero, cargaKg: kg, repeticoes: reps
                )
                if let plano = await viewModel.guardarCargaNoPlano() { onPlanoAtualizado(plano) }
            }
        } acao: {
            trocar(exercicio, jaComecou: !registros.isEmpty)
        }
        // Cada série começa com um cartão novo.
        .id("\(exercicio.id)-\(numero)")
    }

    /// Só dá pra trocar antes da primeira série: depois, o histórico do
    /// exercício ficaria pela metade. O botão continua lá e explica.
    @ViewBuilder
    private func trocar(_ exercicio: Exercicio, jaComecou: Bool) -> some View {
        let botao = Button {
            if jaComecou { avisandoQueJaComecou = true } else { exercicioParaTrocar = exercicio }
        } label: {
            Label("Trocar", systemImage: "arrow.triangle.2.circlepath")
                .font(Theme.Typography.subheadline)
                .fixedSize()
                .padding(.horizontal, Theme.Spacing.md)
                .frame(minHeight: 44)
                .background(Theme.Colors.onPrimary.opacity(0.12), in: Capsule())
                .contentShape(Capsule())
                .opacity(jaComecou ? 0.6 : 1)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Trocar exercício")

        if jaComecou {
            botao.alert("Você já começou este exercício", isPresented: $avisandoQueJaComecou) {
                Button("Entendi", role: .cancel) {}
            } message: {
                Text("Só dá para trocar antes da primeira série.")
            }
        } else {
            botao.requiresPremium(feature: .substituirExercicio, entitlement: container.entitlementService)
        }
    }

    private func frase(_ exercicio: Exercicio) -> some View {
        let faltam = viewModel.totalSeries - viewModel.seriesFeitas
        let texto = viewModel.restEndsAt == nil
            ? WorkoutVoice.serie(
                numero: viewModel.registros(for: exercicio).count + 1, de: exercicio.series,
                feitas: viewModel.seriesFeitas, total: viewModel.totalSeries
            )
            : WorkoutVoice.descanso(faltam: faltam)
        return Text(texto)
            .font(Theme.Typography.title)
            .foregroundStyle(Theme.Colors.text)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
    }

    // MARK: Descanso

    private func descanso(_ exercicio: Exercicio, terminaEm: Date) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            RestCard(
                terminaEm: terminaEm,
                proximo: exercicio.nome,
                onPular: { viewModel.pularDescanso() }
            )
            esforco
            if let sugestao = viewModel.sugestao {
                LoadSuggestionCard(sugestao: sugestao, aceita: viewModel.sugestaoAceita) {
                    viewModel.alternarSugestao()
                }
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: viewModel.sugestao)
    }

    /// Opcional: quem não responde segue o treino normalmente.
    @ViewBuilder
    private var esforco: some View {
        if let serie = viewModel.serieRecente {
            EffortPicker(valor: serie.rpe) { valor in
                Task { await viewModel.anotarEsforco(valor) }
            }
        }
    }

    /// Quando o tempo acaba, avisa com uma vibração e traz a série de volta.
    private func esperarDescanso() async {
        guard let terminaEm = viewModel.restEndsAt else { return }
        try? await Task.sleep(for: .seconds(max(0, terminaEm.timeIntervalSinceNow)))
        guard !Task.isCancelled else { return }
        descansosTerminados += 1
        AccessibilityNotification.Announcement(String(localized: "Descanso terminado")).post()
        viewModel.terminarDescanso()
    }

    // MARK: Detalhes

    /// Uma linha com o que vem depois; o resto do treino só aparece ao tocar.
    private func detalhes(_ atual: Exercicio) -> some View {
        let registros = viewModel.registros(for: atual)
        let proximo = viewModel.exercicios.first { viewModel.status(for: $0) == .pendente }
        return VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            Button {
                withAnimation(.snappy) { mostrandoDetalhes.toggle() }
            } label: {
                HStack(spacing: Theme.Spacing.sm) {
                    Text(proximo.map { String(localized: "A seguir: \($0.nome)") } ?? String(localized: "Último exercício"))
                        .font(Theme.Typography.subtitle)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .rotationEffect(.degrees(mostrandoDetalhes ? 180 : 0))
                }
                .foregroundStyle(Theme.Colors.textMuted)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityHint(mostrandoDetalhes ? "Esconde os detalhes do treino" : "Mostra os detalhes do treino")

            if mostrandoDetalhes {
                if !registros.isEmpty {
                    WorkoutSection(titulo: "SÉRIES FEITAS", itens: registros) { registro in
                        WorkoutRow(
                            marca: .feito,
                            titulo: "\(registro.cargaDisplay) × \(atual.feitoDisplay(registro))",
                            valor: registro.rpe.map { "RPE \($0)" }
                        )
                    }
                }
                outrosExercicios
            }
        }
    }

    private var tudoFeito: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("TREINO COMPLETO")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
            Text("Acabou. Mandou bem.")
                .font(Theme.Typography.title)
            Text("Conclua o treino para ver o resumo.")
                .font(Theme.Typography.subtitle)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.successFill, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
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
        if viewModel.exercicioAtual == nil {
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
