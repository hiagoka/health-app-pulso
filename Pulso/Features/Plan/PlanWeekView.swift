import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, os outros dias
/// numa lista só e o ajuste do plano com IA (premium), que abre ali mesmo.
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    var repetidos: [Int: MusculosRepetidos] = [:]
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onTrocarTreino: (Treino) -> Void = { _ in }
    let ajuste: PlanAdjustmentViewModel
    var onPlano: (Plano) -> Void = { _ in }
    var onPerfil: () -> Void = {}

    @State private var escolhendoTreino = false

    private static let idAjuste = "ajuste"

    private var treinos: [Treino] { plano.semPausados.treinos.sorted { $0.diaIndex < $1.diaIndex } }
    private var proximo: Treino? { treinos.first { $0.diaIndex == semana.proximoDia } }
    /// No lugar do próximo. Com um treino em andamento, não se troca.
    private var opcoesDeTroca: [Treino] {
        guard semana.diaEmAndamento == nil else { return [] }
        return treinos.filter { $0.diaIndex != semana.proximoDia && !semana.diasConcluidos.contains($0.diaIndex) }
    }
    /// O que falta vem antes do que já foi feito.
    private var outros: [Treino] {
        let restantes = treinos.filter { $0.diaIndex != semana.proximoDia }
        return restantes.filter { !semana.diasConcluidos.contains($0.diaIndex) }
            + restantes.filter { semana.diasConcluidos.contains($0.diaIndex) }
    }

    var body: some View {
        ScrollViewReader { rolagem in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    header

                    if let proximo {
                        VStack(spacing: Theme.Spacing.sm) {
                            NextWorkoutCard(
                                treino: proximo,
                                emAndamento: semana.diaEmAndamento == proximo.diaIndex,
                                onTrocar: opcoesDeTroca.isEmpty ? nil : { escolhendoTreino = true },
                                onComecar: { onComecarTreino(proximo) }
                            )
                            .sheet(isPresented: $escolhendoTreino) {
                                WorkoutChoiceView(
                                    atual: proximo, opcoes: opcoesDeTroca, repetidos: repetidos, onEscolher: onTrocarTreino
                                )
                            }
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

                    if !outros.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            titulo(proximo == nil ? "TREINOS DA SEMANA" : "RESTO DA SEMANA")
                            dias
                        }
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
            .animation(.smooth, value: semana.proximoDia)
            // No meio da semana, o cartão abre no fim da tela: leva até ele.
            .onChange(of: ajuste.estado) { _, estado in
                guard estado != .fechado, proximo != nil else { return }
                withAnimation(.smooth) { rolagem.scrollTo(Self.idAjuste, anchor: .center) }
            }
        }
        .background(Theme.Colors.background)
    }

    private func titulo(_ texto: LocalizedStringKey) -> some View {
        Text(texto)
            .font(Theme.Typography.caption)
            .tracking(Theme.Typography.captionTracking)
            .foregroundStyle(Theme.Colors.textMuted)
            .accessibilityAddTraits(.isHeader)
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
            if !treinos.isEmpty { WeekPulse(dias: treinos.map(\.diaIndex), semana: semana) }
        }
    }

    private var dias: some View {
        VStack(spacing: 0) {
            ForEach(Array(outros.enumerated()), id: \.element.id) { indice, treino in
                if indice > 0 {
                    Rectangle()
                        .fill(Theme.Colors.border)
                        .frame(height: 1)
                        .padding(.horizontal, Theme.Spacing.md)
                }
                WorkoutDayRow(
                    treino: treino,
                    concluido: semana.diasConcluidos.contains(treino.diaIndex)
                ) { onComecarTreino(treino) }
            }
        }
        .cardBackground()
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
        entitlementService: MockEntitlementService.premium,
        ajuste: PlanAdjustmentViewModel(
            planRepository: MockPlanRepository(stored: .exemplo), workoutRepository: MockWorkoutSessionRepository()
        )
    )
}
