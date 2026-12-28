import SwiftUI

/// Um número grande da série, para ajustar com menos e mais ou digitar.
/// Feito para ficar sobre um fundo na cor primária.
struct SetStepper: View {
    @Binding var texto: String
    let rotulo: LocalizedStringKey
    let sugestao: String
    /// Aparece no lugar do número enquanto o campo não está em edição.
    var substituto: LocalizedStringKey?
    let teclado: UIKeyboardType
    let emEdicao: Bool
    let onEditar: () -> Void
    let onDiminuir: () -> Void
    let onAumentar: () -> Void

    private var mostrandoSubstituto: Bool { substituto != nil && !emEdicao }

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            botao("minus", action: onDiminuir)
                .accessibilityLabel(Text("Diminuir ") + Text(rotulo))

            VStack(spacing: 0) {
                TextField(
                    text: $texto,
                    prompt: Text(sugestao).foregroundStyle(Theme.Colors.onPrimary.opacity(0.6))
                ) { Text(rotulo) }
                    .keyboardType(teclado)
                    .multilineTextAlignment(.center)
                    .font(Theme.Typography.title)
                    .foregroundStyle(mostrandoSubstituto ? .clear : Theme.Colors.onPrimary)
                    .tint(Theme.Colors.onPrimary)
                    .minimumScaleFactor(0.6)
                    .accessibilityLabel(Text(rotulo))
                    .overlay {
                        if mostrandoSubstituto, let substituto {
                            Text(substituto)
                                .font(Theme.Typography.title3)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                Text(rotulo)
                    .font(Theme.Typography.subheadline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .contentShape(Rectangle())
            .onTapGesture(perform: onEditar)

            botao("plus", action: onAumentar)
                .accessibilityLabel(Text("Aumentar ") + Text(rotulo))
        }
        .foregroundStyle(Theme.Colors.onPrimary)
    }

    private func botao(_ icone: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icone)
                .font(.system(size: 20, weight: .bold))
                .frame(width: 56, height: 56)
                .background(Theme.Colors.onPrimary.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radius.md))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .buttonRepeatBehavior(.enabled)
    }
}

#Preview {
    @Previewable @State var carga = "42,5"
    @Previewable @State var reps = ""
    VStack(spacing: Theme.Spacing.md) {
        SetStepper(
            texto: $carga, rotulo: "carga em kg", sugestao: "0", teclado: .decimalPad,
            emEdicao: false, onEditar: {}, onDiminuir: {}, onAumentar: {}
        )
        SetStepper(
            texto: $reps, rotulo: "repetições", sugestao: "8-10", teclado: .numberPad,
            emEdicao: false, onEditar: {}, onDiminuir: {}, onAumentar: {}
        )
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.primary)
}
