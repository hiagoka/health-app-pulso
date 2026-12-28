import SwiftUI

/// Esforço da série (RPE) de 1 a 10, numa linha só. É opcional: tocar de novo
/// no número escolhido limpa. Feito para ficar sobre a cor primária.
struct EffortPicker: View {
    let valor: Int?
    let onEscolher: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            Text(valor.map { "Esforço \($0) de 10" } ?? "Anotar esforço")
                .font(Theme.Typography.subheadline)
                .accessibilityHidden(true)
            // Com letra muito grande, dez números não cabem numa linha.
            if dynamicTypeSize.isAccessibilitySize {
                linha(1...5)
                linha(6...10)
            } else {
                linha(1...10)
            }
        }
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.selection, trigger: valor)
    }

    private func linha(_ numeros: ClosedRange<Int>) -> some View {
        HStack(spacing: 0) {
            ForEach(numeros, id: \.self, content: botao)
        }
    }

    private func botao(_ numero: Int) -> some View {
        let escolhido = valor == numero
        return Button {
            onEscolher(numero)
        } label: {
            Text("\(numero)")
                .font(Theme.Typography.label)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(escolhido ? Theme.Colors.textOnDark : Theme.Colors.onPrimary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background {
                    if escolhido {
                        Circle()
                            .fill(Theme.Colors.onPrimary)
                            .frame(width: 34, height: 34)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Esforço \(numero) de 10")
        .accessibilityAddTraits(escolhido ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var valor: Int? = 8
    EffortPicker(valor: valor) { valor = valor == $0 ? nil : $0 }
        .foregroundStyle(Theme.Colors.onPrimary)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.primary)
}
