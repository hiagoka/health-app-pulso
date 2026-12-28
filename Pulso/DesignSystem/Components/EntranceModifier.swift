import SwiftUI

/// Entrada em sequência: cada bloco sobe e aparece um pouco depois do
/// anterior, uma única vez. Sem deslocamento quando o usuário pede menos
/// movimento.
private struct EntranceModifier: ViewModifier {
    let ordem: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visivel = false

    func body(content: Content) -> some View {
        content
            .opacity(visivel ? 1 : 0)
            .offset(y: visivel || reduceMotion ? 0 : 20)
            .onAppear {
                withAnimation(.smooth(duration: 0.45).delay(Double(ordem) * 0.08)) { visivel = true }
            }
    }
}

extension View {
    func entrance(_ ordem: Int) -> some View { modifier(EntranceModifier(ordem: ordem)) }
}
