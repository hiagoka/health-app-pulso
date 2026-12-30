import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, a lista dos dias,
/// onde se muda o que fazer em cada um, e o ajuste do plano com IA (premium), que abre ali mesmo.
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    let agenda: AgendaSemana
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onMudar: (AgendaSemana.Mudanca) -> Void = { _ in }
    let ajuste: PlanAdjustmentViewModel
    var onPlano: (Plano) -> Void = { _ in }
    var onPerfil: () -> Void = {}

    /// Uma mudança esperando a pessoa confirmar.
    @State private var pendente: AgendaSemana.Mudanca?
    /// O treino aberto só para ver os exercícios.
    @State private var vendo: Treino?

    private static let idAjuste = "ajuste"

    private var treinos: [Treino] { plano.semPausados.treinos.sorted { $0.diaIndex < $1.diaIndex } }
    private var proximo: Treino? { semana.proximoDia == nil ? nil : agenda.proximo }

    var body: some View {
        ScrollViewReader { rolagem in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    header

                    if let proximo {
                        VStack(spacing: Theme.Spacing.sm) {
                            NextWorkoutCard(
                                treino: proximo,
                                quando: agenda.data(de: proximo).map { agenda.nomeDisplay($0).uppercased() },
                                emAndamento: semana.diaEmAndamento == proximo.diaIndex
                            ) { onComecarTreino(proximo) }
                            WorkoutPreviewRow(exercicios: proximo.exercicios)
                                .id(proximo.diaIndex)
                        }
                        .entrance(1)
                    } else {
                        // Semana fechada é a hora de ajustar a próxima.
                        VStack(spacing: Theme.Spacing.sm) {
                            if ajusteFechado, !treinos.isEmpty { WeekCompleteCard(treinos: treinos.count) }
                            ajustar
                        }
                        .entrance(1)
                    }

                    if !treinos.isEmpty {
                        WeekAgendaCard(agenda: agenda, onMudar: mudar, onVer: { vendo = $0 }, onRepetir: onComecarTreino)
                            .entrance(2)
                    }

                    if !plano.pausados.isEmpty {
                        PausedExercisesRow(exercicios: plano.pausados, falhou: ajuste.falhouAoVoltar) {
                            Task { if let novo = await ajuste.voltarComPausados(plano) { onPlano(novo) } }
                        }
                        .entrance(3)
                    }

                    if proximo != nil {
                        ajustar
                            .entrance(3)
                    }
                }
                .padding(Theme.Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .animation(.smooth, value: ajuste.estado)
            .animation(.smooth, value: agenda)
            // No meio da semana, o cartão abre no fim da tela: leva até ele.
            .onChange(of: ajuste.estado) { _, estado in
                guard estado != .fechado, proximo != nil else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idAjuste, anchor: .center) }
            }
        }
        .background(Theme.Colors.background)
        .alert(
            "Tem certeza?", isPresented: Binding { pendente != nil } set: { if !$0 { pendente = nil } }, presenting: pendente
        ) { mudanca in
            Button("Mudar mesmo assim") { onMudar(mudanca) }
            Button("Voltar", role: .cancel) {}
        } message: { mudanca in
            Text(mudanca.avisoDisplay)
        }
        .sheet(item: $vendo) { treino in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    Text(treino.foco)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    PlanExerciseList(exercicios: treino.exercicios)
                }
                .padding(Theme.Spacing.lg)
            }
            .background(Theme.Colors.background)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private func mudar(_ mudanca: AgendaSemana.Mudanca) {
        if mudanca.conflitos.isEmpty, mudanca.semLugar == nil { onMudar(mudanca) } else { pendente = mudanca }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    Text("Sua semana")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(action: onPerfil) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Theme.Colors.text)
                            .frame(width: 44, height: 44)
                            .background(Theme.Colors.surface, in: Circle())
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel("Seu perfil")
                }
                Text(PlanVoice.semana(feitos: semana.diasConcluidos.count, total: treinos.count))
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            if !treinos.isEmpty { WeekPulse(agenda: agenda) }
        }
    }

    private var ajustar: some View {
        PlanAdjustmentCard(
            viewModel: ajuste, plano: plano, entitlementService: entitlementService, onPlano: onPlano
        )
        .id(Self.idAjuste)
    }

    /// Com o ajuste aberto, ele ocupa o lugar do cartão da semana completa.
    private var ajusteFechado: Bool { ajuste.estado == .fechado }
}

#Preview("Semana começando") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(plano: .exemplo, sessoes: []),
        agenda: .exemplo(),
        entitlementService: MockEntitlementService.free,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Um dia feito") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2),
        agenda: .exemplo(SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2)),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}

#Preview("Semana completa") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: nil),
        agenda: .exemplo(SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: nil)),
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}
