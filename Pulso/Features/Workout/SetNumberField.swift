import SwiftUI
import UIKit

/// Um número grande da série. Tocar abre o teclado com o valor selecionado,
/// para o que for digitado substituir o que já estava preenchido.
struct SetNumberField: View {
    @Binding var texto: String
    let rotulo: LocalizedStringKey
    let nome: LocalizedStringKey
    let teclado: UIKeyboardType

    var body: some View {
        VStack(spacing: 0) {
            TextField(text: $texto, prompt: Text(verbatim: "0").foregroundStyle(Theme.Colors.onPrimary.opacity(0.6))) {
                Text(nome)
            }
            .keyboardType(teclado)
            .multilineTextAlignment(.center)
            .font(Theme.Typography.largeTitle)
            .minimumScaleFactor(0.5)
            .tint(Theme.Colors.onPrimary)
            .accessibilityLabel(Text(nome))
            Text(rotulo)
                .font(Theme.Typography.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity)
        .background(Theme.Colors.onPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .contentShape(Rectangle())
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { aviso in
            guard let campo = aviso.object as? UITextField else { return }
            // O SwiftUI ainda posiciona o cursor depois deste aviso.
            Task { @MainActor in campo.selectAll(nil) }
        }
    }
}

#Preview {
    @Previewable @State var carga = "42,5"
    SetNumberField(texto: $carga, rotulo: "kg", nome: "Carga em kg", teclado: .decimalPad)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.primary)
}
