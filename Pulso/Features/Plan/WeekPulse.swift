import SwiftUI

/// Progresso da semana como linha de batimento: uma batida por treino, verde
/// quando feito, na cor primária quando é o próximo. A linha se desenha ao
/// abrir, e de novo na batida que muda de situação.
struct WeekPulse: View {
    /// Na ordem da semana (ver `SemanaTreinos.sequencia`).
    let dias: [Int]
    let semana: SemanaTreinos
    /// O dia da semana de cada batida. Vazio, mostra a posição.
    var nomes: [String] = []

    @State private var abriu = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(dias.enumerated()), id: \.offset) { indice, dia in
                VStack(spacing: dynamicTypeSize.isAccessibilitySize ? Theme.Spacing.md : Theme.Spacing.xs) {
                    ZStack {
                        BeatLine(cor: Theme.Colors.borderStrong)
                        if let cor = destaque(dia) {
                            DrawnBeat(cor: cor, atraso: atraso(dia, indice: indice))
                                .id(semana.diasConcluidos.contains(dia))
                        }
                    }
                    .frame(height: 36)
                    rotulo(dia, nome: nomes.indices.contains(indice) ? nomes[indice] : "\(indice + 1)")
                        .frame(minHeight: 16)
                }
            }
        }
        .onAppear { abriu = true }
        .animation(.bouncy, value: semana)
        .sensoryFeedback(.success, trigger: semana.diasConcluidos.count) { antes, depois in depois > antes }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func rotulo(_ dia: Int, nome: String) -> some View {
        if semana.diasConcluidos.contains(dia) {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Theme.Colors.success)
                .transition(.scale.combined(with: .opacity))
        } else {
            Text(nome)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .font(Theme.Typography.caption)
                .foregroundStyle(dia == semana.proximoDia ? Theme.Colors.primaryText : Theme.Colors.textMuted)
        }
    }

    /// Ao abrir, as batidas se desenham em sequência. Depois, a que acabou de
    /// ser concluída vem na hora e a próxima logo em seguida.
    private func atraso(_ dia: Int, indice: Int) -> Double {
        guard abriu else { return 0.2 + Double(indice) * 0.35 }
        return semana.diasConcluidos.contains(dia) ? 0 : 0.5
    }

    private func destaque(_ dia: Int) -> Color? {
        if semana.diasConcluidos.contains(dia) { return Theme.Colors.successFill }
        return dia == semana.proximoDia ? Theme.Colors.primary : nil
    }
}

private struct BeatLine: View {
    let cor: Color
    var progresso: CGFloat = 1

    var body: some View {
        PulseLine(beats: 1)
            .trim(from: 0, to: progresso)
            .stroke(cor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
    }
}

/// Batida que se desenha da esquerda para a direita quando aparece.
private struct DrawnBeat: View {
    let cor: Color
    let atraso: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progresso: CGFloat = 0

    var body: some View {
        BeatLine(cor: cor, progresso: reduceMotion ? 1 : progresso)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).delay(atraso)) { progresso = 1 }
            }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        WeekPulse(dias: [1], semana: SemanaTreinos(diasConcluidos: [], diaEmAndamento: nil, proximoDia: 1))
        WeekPulse(dias: [1, 2, 3], semana: SemanaTreinos(diasConcluidos: [1], diaEmAndamento: nil, proximoDia: 2))
        WeekPulse(dias: Array(1...7), semana: SemanaTreinos(diasConcluidos: [1, 2, 3], diaEmAndamento: nil, proximoDia: 4))
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
