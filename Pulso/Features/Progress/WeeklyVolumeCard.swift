import SwiftUI

/// Quanto foi levantado em cada semana, com a atual em destaque.
struct WeeklyVolumeCard: View {
    let semanas: [PontoSemanal]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var abriu = false

    private static let altura: CGFloat = 110
    private var maior: Double { max(1, semanas.map(\.volumeKg).max() ?? 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("PESO LEVANTADO NA SEMANA")
                    .font(Theme.Typography.caption)
                    .tracking(Theme.Typography.captionTracking)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text((semanas.last?.volumeKg ?? 0).volumeDisplay)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .accessibilityElement(children: .combine)

            HStack(alignment: .bottom, spacing: Theme.Spacing.sm) {
                ForEach(Array(semanas.enumerated()), id: \.element.id) { indice, semana in
                    barra(semana, indice: indice)
                }
            }
            .frame(height: Self.altura, alignment: .bottom)

            HStack {
                if let primeira = semanas.first {
                    Text(primeira.inicioSemana, format: .dateTime.day().month(.abbreviated))
                }
                Spacer()
                Text("esta semana")
            }
            .font(Theme.Typography.subheadline)
            .foregroundStyle(Theme.Colors.textMuted)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .onAppear { abriu = true }
    }

    private func barra(_ semana: PontoSemanal, indice: Int) -> some View {
        let atual = indice == semanas.count - 1
        // Semana parada fica com um toco, para o ritmo continuar visível.
        let cheia = max(Theme.Spacing.sm, Self.altura * semana.volumeKg / maior)
        return RoundedRectangle(cornerRadius: Theme.Radius.sm)
            .fill(atual ? Theme.Colors.primary : Theme.Colors.borderStrong)
            .frame(maxWidth: .infinity)
            .frame(height: abriu || reduceMotion ? cheia : Theme.Spacing.sm)
            .animation(reduceMotion ? nil : .bouncy(duration: 0.6).delay(Double(indice) * 0.05), value: abriu)
            .accessibilityElement()
            .accessibilityLabel(Text("Semana de \(semana.inicioSemana, format: .dateTime.day().month(.wide))"))
            .accessibilityValue(semana.volumeKg.volumeDisplay)
    }
}

#Preview {
    WeeklyVolumeCard(semanas: [0, 0, 3_100, 3_300, 0, 3_700, 3_900, 2_400].enumerated().map { i, volume in
        PontoSemanal(inicioSemana: .now.addingTimeInterval(Double(i - 7) * 604_800), volumeKg: volume, treinos: 2)
    })
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
