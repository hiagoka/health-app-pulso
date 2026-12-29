import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, os outros dias
/// numa lista só e o ajuste do plano com IA (premium).
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onAjustar: () -> Void = {}

    private var treinos: [Treino] { plano.treinos.sorted { $0.diaIndex < $1.diaIndex } }
    private var proximo: Treino? { treinos.first { $0.diaIndex == semana.proximoDia } }
    /// O que falta vem antes do que já foi feito.
    private var outros: [Treino] {
        let restantes = treinos.filter { $0.diaIndex != semana.proximoDia }
        return restantes.filter { !semana.diasConcluidos.contains($0.diaIndex) }
            + restantes.filter { semana.diasConcluidos.contains($0.diaIndex) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header

                if let proximo {
                    VStack(spacing: Theme.Spacing.sm) {
                        NextWorkoutCard(
                            treino: proximo,
                            emAndamento: semana.diaEmAndamento == proximo.diaIndex
                        ) { onComecarTreino(proximo) }
                        WorkoutPreviewRow(exercicios: proximo.exercicios)
                            .id(proximo.diaIndex)
                    }
                    .entrance(1)
                } else {
                    // Semana fechada é a hora de ajustar a próxima.
                    VStack(spacing: Theme.Spacing.sm) {
                        WeekCompleteCard(treinos: treinos.count)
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

                if proximo != nil {
                    ajustar
                        .entrance(3)
                }
            }
            .padding(Theme.Spacing.lg)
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
                Text("Sua semana")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.text)
                Text(PlanVoice.semana(feitos: semana.diasConcluidos.count, total: treinos.count))
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            WeekPulse(dias: treinos.map(\.diaIndex), semana: semana)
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
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private var ajustar: some View {
        Button(action: onAjustar) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 48, height: 48)
                    .foregroundStyle(Theme.Colors.ai)
                    .background(Theme.Colors.aiSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ajustar plano com IA")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                    Text("A partir do que você treinou")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: entitlementService.isPremium ? "chevron.right" : "lock.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.aiSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .requiresPremium(feature: .ajustarPlano, entitlement: entitlementService)
    }
}

#Preview("Semana começando") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(plano: .exemplo, sessoes: []),
        entitlementService: MockEntitlementService.free
    )
}

#Preview("Um dia feito") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2),
        entitlementService: MockEntitlementService.premium
    )
}

#Preview("Semana completa") {
    PlanWeekView(
        plano: .exemplo,
        semana: SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: nil),
        entitlementService: MockEntitlementService.premium
    )
}
