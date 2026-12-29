import Charts
import SwiftUI

/// A maior carga de um exercício e a linha de como ela chegou até ali. Junta o
/// recorde e a evolução; o nome do exercício é o seletor.
struct LoadProgressCard: View {
    let exercicios: [String]
    /// Os que já saíram do plano.
    var antigos: [String] = []
    @Binding var selecionado: String?
    let evolucao: EvolucaoCarga

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var desenhada: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("SUA MAIOR CARGA")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .foregroundStyle(Theme.Colors.textMuted)
                seletor
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(evolucao.maior.cargaDisplay)
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.energy)
                    .contentTransition(.numericText(value: evolucao.maior))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                legenda
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            if evolucao.temLinha { grafico }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .cardBackground()
        .animation(.smooth, value: selecionado)
    }

    private var seletor: some View {
        Menu {
            // Um Picker aqui dentro esconderia os títulos das seções.
            if antigos.isEmpty {
                opcoes(exercicios)
            } else {
                if !exercicios.isEmpty {
                    Section("No plano atual") { opcoes(exercicios) }
                }
                Section("Fora do plano atual") { opcoes(antigos) }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                Text(selecionado ?? "")
                    .font(Theme.Typography.title3)
                    .multilineTextAlignment(.leading)
                Image(systemName: "chevron.down")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.Colors.text)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Exercício")
        .accessibilityValue(selecionado ?? "")
    }

    private func opcoes(_ nomes: [String]) -> some View {
        ForEach(nomes, id: \.self) { nome in
            Toggle(nome, isOn: Binding(get: { selecionado == nome }, set: { _ in selecionado = nome }))
        }
    }

    private var legenda: Text {
        if !evolucao.temLinha { return Text("Repita este exercício para ver sua evolução.") }
        let inicio = evolucao.inicial.data.formatted(.dateTime.day().month(.abbreviated))
        if evolucao.ganhoKg > 0 { return Text("\(evolucao.ganhoKg.cargaDisplay) a mais desde \(inicio)") }
        return Text("A mesma marca desde \(inicio)")
    }

    private var grafico: some View {
        Chart {
            ForEach(evolucao.pontos) { ponto in
                LineMark(
                    x: .value("Data", ponto.data),
                    y: .value("Carga (kg)", ponto.cargaMaximaKg)
                )
                .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Theme.Colors.energyFill)
            }
            if let ultimo = evolucao.pontos.last {
                PointMark(
                    x: .value("Data", ultimo.data),
                    y: .value("Carga (kg)", ultimo.cargaMaximaKg)
                )
                .symbolSize(140)
                .foregroundStyle(Theme.Colors.energyFill)
            }
        }
        // A folga deixa a ponta da linha inteira dentro do gráfico.
        .chartYScale(domain: .automatic(includesZero: false), range: .plotDimension(padding: Theme.Spacing.sm))
        .chartXScale(range: .plotDimension(padding: Theme.Spacing.sm))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: 120)
        // A linha se desenha da esquerda para a direita ao abrir e a cada troca.
        .mask(alignment: .leading) {
            Rectangle().scaleEffect(x: reduceMotion ? 1 : desenhada, anchor: .leading)
        }
        .id(selecionado)
        .onAppear {
            desenhada = 0
            withAnimation(.easeInOut(duration: 0.9).delay(0.2)) { desenhada = 1 }
        }
        .accessibilityLabel("Gráfico de evolução de carga")
    }
}

#Preview {
    @Previewable @State var nome: String? = "Supino reto"
    let pontos = [40.0, 42.5, 42.5, 45, 50].enumerated().map { i, carga in
        PontoEvolucao(data: .now.addingTimeInterval(Double(i - 5) * 604_800), cargaMaximaKg: carga)
    }
    VStack(spacing: Theme.Spacing.lg) {
        if let varios = EvolucaoCarga(pontos: pontos), let um = EvolucaoCarga(pontos: Array(pontos.prefix(1))) {
            LoadProgressCard(exercicios: ["Supino reto", "Puxada frontal"], antigos: ["Leg press"], selecionado: $nome, evolucao: varios)
            LoadProgressCard(exercicios: ["Supino reto"], selecionado: $nome, evolucao: um)
        }
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
