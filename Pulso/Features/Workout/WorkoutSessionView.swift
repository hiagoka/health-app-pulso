import SwiftUI

/// Tela do treino do dia: cronômetro, progresso, o exercício atual expandido
/// com entrada de carga/reps/RPE por série, os próximos exercícios
/// recolhidos, e o descanso entre séries.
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
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: Theme.Spacing.md) {
                    restBanner
                    ForEach(viewModel.exercicios) { exercicio in
                        exercicioRow(exercicio)
                    }
                }
                .padding(Theme.Spacing.md)
            }
            if viewModel.treinoConcluido {
                footer
            }
        }
        .background(Theme.Colors.background)
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Theme.Colors.surface, in: Circle())
                        .foregroundStyle(Theme.Colors.text)
                }
                .accessibilityLabel("Sair do treino")

                Spacer()

                VStack(spacing: 2) {
                    Text(viewModel.treino.foco)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(formatted(viewModel.elapsed(at: context.date)))
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.primaryText)
                    }
                }

                Spacer()

                Button("Finalizar") {
                    Task {
                        if let sessao = await viewModel.concluirTreino() {
                            onConcluido(viewModel.treino, sessao)
                        }
                    }
                }
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.text)
                .padding(.horizontal, Theme.Spacing.sm)
                .frame(height: 44)
                .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(viewModel.seriesFeitas)")
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.text)
                    Text("/\(viewModel.totalSeries) séries")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                    Spacer()
                }
                HStack(spacing: 4) {
                    ForEach(viewModel.exercicios) { exercicio in
                        Capsule()
                            .fill(progressColor(for: exercicio))
                            .frame(height: 6)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
    }

    private func progressColor(for exercicio: Exercicio) -> Color {
        switch viewModel.status(for: exercicio) {
        case .concluido: Theme.Colors.successFill
        case .atual: Theme.Colors.primary
        case .pendente: Theme.Colors.surfaceElevated
        }
    }

    private func formatted(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    // MARK: Rest banner

    @ViewBuilder
    private var restBanner: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let restante = viewModel.restRemaining(at: context.date), let exercicio = viewModel.exercicioAtual {
                let total = viewModel.restTotal(for: exercicio)
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: "timer")
                        .foregroundStyle(Theme.Colors.success)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .lastTextBaseline, spacing: 6) {
                            Text("Descanso").font(Theme.Typography.subheadline).foregroundStyle(Theme.Colors.text)
                            Text(formatted(TimeInterval(restante)))
                                .font(Theme.Typography.title3)
                                .foregroundStyle(Theme.Colors.success)
                        }
                        GeometryReader { geo in
                            Capsule()
                                .fill(Theme.Colors.successSoft)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(Theme.Colors.successFill)
                                        .frame(width: geo.size.width * (1 - Double(restante) / Double(max(total, 1))))
                                }
                        }
                        .frame(height: 6)
                    }
                    Button("Pular") { viewModel.pularDescanso() }
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.text)
                        .padding(.horizontal, Theme.Spacing.sm)
                        .frame(height: 40)
                        .background(Theme.Colors.background, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                }
                .padding(Theme.Spacing.sm + Theme.Spacing.xs)
                .background(Theme.Colors.successSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
            }
        }
    }

    // MARK: Exercise rows

    @ViewBuilder
    private func exercicioRow(_ exercicio: Exercicio) -> some View {
        switch viewModel.status(for: exercicio) {
        case .atual:
            ActiveExerciseCard(
                exercicio: exercicio,
                registros: viewModel.registros(for: exercicio),
                entitlement: container.entitlementService,
                // Só dá pra trocar antes da primeira série: depois, o histórico
                // do exercício ficaria pela metade.
                onTrocar: viewModel.registros(for: exercicio).isEmpty ? { exercicioParaTrocar = exercicio } : nil,
                onLogSerie: { numero, kg, reps, rpe in
                    Task { await viewModel.logSerie(exercicio: exercicio, numero: numero, cargaKg: kg, repeticoes: reps, rpe: rpe) }
                }
            )
        case .concluido:
            CompactExercicioRow(
                exercicio: exercicio,
                status: .concluido,
                subtitulo: resumo(for: exercicio)
            )
        case .pendente:
            CompactExercicioRow(
                exercicio: exercicio,
                status: .pendente,
                subtitulo: "Alvo \(exercicio.series)×\(exercicio.repsAlvo) · \(formattedKg(exercicio.cargaAlvoKg)) kg"
            )
        }
    }

    private func resumo(for exercicio: Exercicio) -> String {
        let registros = viewModel.registros(for: exercicio)
        let volume = registros.reduce(0.0) { $0 + $1.cargaKg * Double($1.repeticoes) }
        return "\(registros.count) séries · \(formattedKg(volume)) kg no total"
    }

    private func formattedKg(_ valor: Double) -> String {
        valor.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(valor)) : String(format: "%.1f", valor)
    }

    private var footer: some View {
        PrimaryButton(title: "Concluir treino") {
            Task {
                if let sessao = await viewModel.concluirTreino() {
                    onConcluido(viewModel.treino, sessao)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.background)
    }
}

// MARK: - Compact row (done / pending)

private struct CompactExercicioRow: View {
    let exercicio: Exercicio
    let status: ExercicioExecucaoStatus
    let subtitulo: String

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .strokeBorder(status == .concluido ? Color.clear : Theme.Colors.textFaint, style: StrokeStyle(lineWidth: 2, dash: status == .pendente ? [3, 3] : []))
                    .background(Circle().fill(status == .concluido ? Theme.Colors.successFill : .clear))
                    .frame(width: 34, height: 34)
                if status == .concluido {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Color(hex: 0x06231A))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(exercicio.nome)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text(subtitulo)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
    }
}

// MARK: - Active exercise card

private struct ActiveExerciseCard: View {
    let exercicio: Exercicio
    let registros: [RegistroSerie]
    let entitlement: any EntitlementService
    let onTrocar: (() -> Void)?
    let onLogSerie: (Int, Double, Int, Int?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text("EXERCÍCIO ATUAL")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .foregroundStyle(Theme.Colors.primaryText)
                Text(exercicio.nome)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.text)
                Text("Alvo \(exercicio.series)×\(exercicio.repsAlvo) · \(exercicio.cargaAlvoKg.formatted()) kg")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                if let onTrocar {
                    Button(action: onTrocar) {
                        Label("Trocar exercício", systemImage: "arrow.triangle.2.circlepath")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.ai)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, Theme.Spacing.xs)
                    .requiresPremium(feature: .substituirExercicio, entitlement: entitlement)
                }
            }

            VStack(spacing: 6) {
                ForEach(1...exercicio.series, id: \.self) { numero in
                    if let registro = registros.first(where: { $0.numero == numero }) {
                        doneRow(numero: numero, registro: registro)
                    } else if numero == registros.count + 1 {
                        SetInputRow(exercicio: exercicio, numero: numero, onSalvar: onLogSerie)
                            .id("\(exercicio.id)-\(numero)")
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.xl)
                .strokeBorder(Theme.Colors.primary, lineWidth: 2)
        }
    }

    private func doneRow(numero: Int, registro: RegistroSerie) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Text("\(numero)")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.successFill)
                .frame(width: 24)
            Text("\(registro.cargaKg.formatted()) kg")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(exercicio.alvoEmSegundos ? "\(registro.repeticoes)s" : "\(registro.repeticoes) reps")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
            if let rpe = registro.rpe {
                Text("RPE \(rpe)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.Colors.successFill)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.sm)
        .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
    }
}

// MARK: - Editable row for the next set

private struct SetInputRow: View {
    let exercicio: Exercicio
    let numero: Int
    let onSalvar: (Int, Double, Int, Int?) -> Void

    @State private var kgText: String
    @State private var repsText: String
    @State private var rpe: Int?

    init(exercicio: Exercicio, numero: Int, onSalvar: @escaping (Int, Double, Int, Int?) -> Void) {
        self.exercicio = exercicio
        self.numero = numero
        self.onSalvar = onSalvar
        _kgText = State(initialValue: exercicio.cargaAlvoKg.formatted())
        _repsText = State(initialValue: "")
    }

    private var podeSalvar: Bool {
        Double(kgText.replacingOccurrences(of: ",", with: ".")) != nil && Int(repsText) != nil
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                Text("\(numero)")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.primaryText)
                    .frame(width: 24)

                TextField("kg", text: $kgText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(Theme.Typography.body)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.background, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))

                TextField(exercicio.repsAlvo, text: $repsText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(Theme.Typography.body)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.background, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))

                Button {
                    guard let kg = Double(kgText.replacingOccurrences(of: ",", with: ".")), let reps = Int(repsText) else { return }
                    onSalvar(numero, kg, reps, rpe)
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .heavy))
                        .frame(width: 44, height: 44)
                        .foregroundStyle(podeSalvar ? Theme.Colors.onPrimary : Theme.Colors.textFaint)
                        .background(podeSalvar ? Theme.Colors.primary : Theme.Colors.background, in: Circle())
                }
                .disabled(!podeSalvar)
                .accessibilityLabel("Marcar série \(numero) como feita")
            }

            HStack(spacing: 6) {
                Text("RPE").font(Theme.Typography.subheadline).foregroundStyle(Theme.Colors.textMuted)
                ForEach(1...10, id: \.self) { valor in
                    Button {
                        rpe = valor
                    } label: {
                        Text("\(valor)")
                            .font(Theme.Typography.subheadline)
                            .frame(width: 26, height: 26)
                            .foregroundStyle(rpe == valor ? Theme.Colors.onPrimary : Theme.Colors.text)
                            .background(rpe == valor ? Theme.Colors.primary : Theme.Colors.background, in: Circle())
                    }
                }
            }
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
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
