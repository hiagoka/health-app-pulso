import SwiftUI

/// Visão da semana 1: um card por dia de treino, com o foco e a lista de
/// exercícios.
struct PlanWeekView: View {
    let plano: Plano

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Semana 1")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Colors.text)
                    Text("\(plano.diasPorSemana) dias por semana · \(plano.objetivo.displayName)")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }

                ForEach(plano.treinos.sorted { $0.diaIndex < $1.diaIndex }) { treino in
                    treinoCard(treino)
                }
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.Colors.background)
    }

    private func treinoCard(_ treino: Treino) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Dia \(treino.diaIndex) · \(treino.foco)")
                .font(Theme.Typography.label)
                .foregroundStyle(Theme.Colors.text)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                ForEach(treino.exercicios) { exercicio in
                    exercicioRow(exercicio)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(Theme.Colors.border, lineWidth: 1)
        }
    }

    private func exercicioRow(_ exercicio: Exercicio) -> some View {
        HStack {
            Text(exercicio.nome)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.text)
            Spacer()
            Text("\(exercicio.series)×\(exercicio.repsAlvo) · \(formatted(exercicio.cargaAlvoKg)) kg")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textMuted)
        }
    }

    private func formatted(_ carga: Double) -> String {
        carga.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(carga)) : String(format: "%.1f", carga)
    }
}

#Preview {
    PlanWeekView(plano: .exemplo)
}
