import SwiftUI

/// Resumo da sessão concluída: duração, volume, séries e RPE médio, mais a
/// lista de exercícios feitos.
struct WorkoutSummaryView: View {
    let treino: Treino
    let sessao: SessaoTreino
    let onFechar: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                header

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.sm) {
                    stat("DURAÇÃO", value: duracaoFormatada, unidade: "min")
                    stat("VOLUME", value: formattedKg(sessao.volumeTotalKg), unidade: "kg")
                    stat("SÉRIES", value: "\(sessao.registros.count)", unidade: "/\(totalSeries)")
                    if let rpeMedio = sessao.rpeMedio {
                        stat("RPE MÉDIO", value: String(format: "%.1f", rpeMedio), unidade: nil)
                    }
                }

                exercisesCard
            }
            .padding(Theme.Spacing.lg)
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Salvar treino", action: onFechar)
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.background)
        }
        .background(Theme.Colors.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("TREINO CONCLUÍDO")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.success)
            Text("\(treino.foco), feito.")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.text)
        }
    }

    private func stat(_ titulo: String, value: String, unidade: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo)
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(value)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.text)
                if let unidade {
                    Text(unidade)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
    }

    private var exercisesCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("EXERCÍCIOS")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
                .foregroundStyle(Theme.Colors.textMuted)

            VStack(spacing: Theme.Spacing.xs) {
                ForEach(treino.exercicios) { exercicio in
                    let registros = sessao.registros(para: exercicio.id)
                    if !registros.isEmpty {
                        exerciseRow(exercicio, registros: registros)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
    }

    private func exerciseRow(_ exercicio: Exercicio, registros: [RegistroSerie]) -> some View {
        let cargas = registros.map(\.cargaKg)
        let faixa = cargas.min() == cargas.max()
            ? formattedKg(cargas.min() ?? 0)
            : "\(formattedKg(cargas.min() ?? 0))–\(formattedKg(cargas.max() ?? 0))"
        let rpeMedio = registros.compactMap(\.rpe)
        let rpeLabel = rpeMedio.isEmpty ? nil : "RPE \(Int((Double(rpeMedio.reduce(0, +)) / Double(rpeMedio.count)).rounded()))"

        return HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.Colors.successFill)
            VStack(alignment: .leading, spacing: 1) {
                Text(exercicio.nome)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text("\(registros.count) séries · \(faixa) kg")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            Spacer()
            if let rpeLabel {
                Text(rpeLabel)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private var totalSeries: Int {
        treino.exercicios.reduce(0) { $0 + $1.series }
    }

    private var duracaoFormatada: String {
        guard let duracao = sessao.duracao else { return "—" }
        return "\(Int((duracao / 60).rounded()))"
    }

    private func formattedKg(_ valor: Double) -> String {
        valor.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(valor)) : String(format: "%.1f", valor)
    }
}

#Preview {
    let exercicio1 = Treino.exemplo.exercicios[0]
    let exercicio2 = Treino.exemplo.exercicios.count > 1 ? Treino.exemplo.exercicios[1] : exercicio1
    let sessao = SessaoTreino(
        id: "1", diaIndex: Treino.exemplo.diaIndex,
        iniciadaEm: Date().addingTimeInterval(-48 * 60), concluidaEm: .now,
        registros: [
            RegistroSerie(id: "1", exercicioId: exercicio1.id, numero: 1, cargaKg: 40, repeticoes: 10, rpe: 7, completedAt: .now),
            RegistroSerie(id: "2", exercicioId: exercicio1.id, numero: 2, cargaKg: 42.5, repeticoes: 9, rpe: 8, completedAt: .now),
            RegistroSerie(id: "3", exercicioId: exercicio2.id, numero: 1, cargaKg: 15, repeticoes: 12, rpe: 7, completedAt: .now),
        ]
    )
    return WorkoutSummaryView(treino: .exemplo, sessao: sessao, onFechar: {})
}
