import SwiftUI

/// Exercícios de um dia do plano: número, nome com o alvo embaixo e a carga à
/// direita. Com `limite`, o resto fica atrás de "Ver mais".
struct PlanExerciseList: View {
    let exercicios: [Exercicio]
    var limite: Int?

    @State private var mostrandoTodos = false

    private var ordenados: [Exercicio] { exercicios.sorted { $0.ordem < $1.ordem } }

    /// Esconder um só exercício não economiza espaço: o botão ocupa o mesmo.
    private var visiveis: [Exercicio] {
        guard let limite, !mostrandoTodos, ordenados.count > limite + 1 else { return ordenados }
        return Array(ordenados.prefix(limite))
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(visiveis.enumerated()), id: \.element.id) { indice, exercicio in
                if indice > 0 { divisor }
                row(exercicio, numero: indice + 1)
            }
            if visiveis.count < ordenados.count {
                divisor
                Button {
                    withAnimation(.snappy) { mostrandoTodos = true }
                } label: {
                    Label("Ver mais \(ordenados.count - visiveis.count) exercícios", systemImage: "chevron.down")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.primaryText)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
    }

    private var divisor: some View {
        Rectangle()
            .fill(Theme.Colors.border)
            .frame(height: 1)
    }

    private func row(_ exercicio: Exercicio, numero: Int) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Text("\(numero)")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textMuted)
                .frame(minWidth: 16, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(exercicio.nome)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text(exercicio.alvoDisplay)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(exercicio.cargaDisplay)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(exercicio.cargaAlvoKg > 0 ? Theme.Colors.text : Theme.Colors.textMuted)
        }
        .padding(.vertical, Theme.Spacing.sm + Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PlanExerciseList(exercicios: Plano.exemplo.treinos[0].exercicios)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
