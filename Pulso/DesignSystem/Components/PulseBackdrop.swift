import SwiftUI

/// Batimento ao fundo de um cartão colorido: a linha apagada, com um trecho de
/// luz passando. Fica à direita e some à esquerda, para não disputar com o
/// texto. O cartão precisa recortar o que passa da borda.
struct PulseBackdrop: View {
    var body: some View {
        PulseLine(beats: 1)
            .stroke(
                LinearGradient(
                    colors: [.clear, Theme.Colors.onPrimary.opacity(0.1)],
                    startPoint: UnitPoint(x: 0.25, y: 0.5),
                    endPoint: UnitPoint(x: 0.6, y: 0.5)
                ),
                style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round)
            )
            .overlay {
                PulseTrace(color: Theme.Colors.textOnDark.opacity(0.55), lineWidth: 4)
                    .mask {
                        LinearGradient(
                            colors: [.clear, .black],
                            startPoint: UnitPoint(x: 0.35, y: 0.5),
                            endPoint: UnitPoint(x: 0.6, y: 0.5)
                        )
                        // A ponta da linha passa um pouco da moldura.
                        .padding(-Theme.Spacing.sm)
                    }
            }
            .padding(.vertical, Theme.Spacing.lg)
            .offset(x: 90)
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        ForEach([Theme.Colors.primary, Theme.Colors.successFill], id: \.self) { cor in
            PulseBackdrop()
                .frame(height: 240)
                .background(cor)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        }
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
