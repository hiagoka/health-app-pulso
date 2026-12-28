import SwiftUI

/// Visão da semana: o progresso, o próximo treino em destaque, os outros dias
/// em linhas compactas e, no fim, o ajuste do plano com IA (premium).
struct PlanWeekView: View {
    let plano: Plano
    let semana: SemanaTreinos
    let entitlementService: any EntitlementService
    var onComecarTreino: (Treino) -> Void = { _ in }
    var onAjustar: () -> Void = {}

    private var treinos: [Treino] { plano.treinos.sorted { $0.diaIndex < $1.diaIndex } }
    private var proximo: Treino? { treinos.first { $0.diaIndex == semana.proximoDia } }
    private var outros: [Treino] { treinos.filter { $0.diaIndex != semana.proximoDia } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header

                if let proximo {
                    NextWorkoutCard(
                        treino: proximo,
                        emAndamento: semana.diaEmAndamento == proximo.diaIndex
                    ) { onComecarTreino(proximo) }
                    .entrance(1)

                    VStack(alignment: .leading, spacing: 0) {
                        titulo("EXERCÍCIOS")
                        PlanExerciseList(exercicios: proximo.exercicios, limite: 3)
                            .id(proximo.diaIndex)
                    }
                    .entrance(2)
                } else {
                    semanaCompleta
                        .entrance(1)
                }

                if !outros.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        titulo(proximo == nil ? "TREINOS DA SEMANA" : "OUTROS DIAS")
                        ForEach(outros) { treino in
                            WorkoutDayRow(
                                treino: treino,
                                concluido: semana.diasConcluidos.contains(treino.diaIndex)
                            ) { onComecarTreino(treino) }
                        }
                    }
                    .entrance(3)
                }

                ajustar
                    .entrance(4)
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
                Text("\(plano.objetivo.displayName) · \(semana.diasConcluidos.count) de \(treinos.count) feitos")
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            WeekPulse(dias: treinos.map(\.diaIndex), semana: semana)
        }
    }

    private var semanaCompleta: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("SEMANA COMPLETA")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.success)
            Text("Todos os treinos feitos")
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.text)
            Text("Descanse. Na próxima semana, o ciclo começa de novo.")
                .font(Theme.Typography.subtitle)
                .foregroundStyle(Theme.Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.successSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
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
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.lg)
                    .strokeBorder(Theme.Colors.border, lineWidth: 1)
            }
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
