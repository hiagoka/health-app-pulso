import SwiftUI

/// Esforço da série (RPE) de 1 a 10, numa linha só, com um rosto
/// que vai do tranquilo ao exausto. É opcional: tocar de novo
/// no número escolhido limpa. Feito para ficar sobre a cor primária.
struct EffortPicker: View {
    let valor: Int?
    let onEscolher: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            nivel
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

    /// Um rosto só, que muda com o número. Sem escolha, explica as pontas.
    private var nivel: some View {
        let nivel = valor.map(EffortLevel.init(rpe:))
        return HStack(spacing: Theme.Spacing.sm) {
            Text(verbatim: nivel?.rosto ?? "😶")
                .font(Theme.Typography.largeTitle)
                .fixedSize()
                .opacity(nivel == nil ? 0.6 : 1)
                .id(nivel?.rosto)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
            Text(nivel?.nome ?? String(localized: "Esforço: 1 leve, 10 máximo"))
                .font(nivel == nil ? Theme.Typography.subheadline : Theme.Typography.label.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(minHeight: 44)
        .animation(.bouncy(duration: 0.35), value: valor)
        .accessibilityHidden(true)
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
        .accessibilityHint(EffortLevel(rpe: numero).nome)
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
