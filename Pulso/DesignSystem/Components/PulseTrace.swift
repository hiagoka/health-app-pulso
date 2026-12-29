import SwiftUI

/// Um trecho de luz que percorre a linha de batimento, como num monitor
/// cardíaco, com uma pausa entre as passagens. Parado (invisível) quando o
/// usuário pede menos movimento.
struct PulseTrace: View {
    let color: Color
    let lineWidth: CGFloat
    var beats = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fase: CGFloat = 0

    var body: some View {
        TraceShape(beats: beats, fase: fase)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            .onAppear {
                guard !reduceMotion else { return }
                fase = 0
                withAnimation(.linear(duration: 3.6).repeatForever(autoreverses: false)) { fase = 1 }
            }
            .accessibilityHidden(true)
    }
}

private struct TraceShape: Shape {
    /// Fração da linha iluminada de cada vez.
    private static let comprimento: CGFloat = 0.3
    /// Parte do ciclo em movimento; o resto é a pausa.
    private static let movimento: CGFloat = 0.6

    let beats: Int
    var fase: CGFloat

    var animatableData: CGFloat {
        get { fase }
        set { fase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let frente = fase / Self.movimento * (1 + Self.comprimento)
        let inicio = max(0, frente - Self.comprimento)
        let fim = min(1, frente)
        guard inicio < fim else { return Path() }
        return PulseLine(beats: beats).path(in: rect).trimmedPath(from: inicio, to: fim)
    }
}

#Preview {
    PulseTrace(color: Theme.Colors.primary, lineWidth: 4)
        .frame(height: 120)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
