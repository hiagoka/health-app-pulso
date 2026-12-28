import SwiftUI

/// Esforço da série (RPE) de 1 a 10, numa linha só, com um rosto
/// que vai do tranquilo ao exausto. É opcional: tocar de novo
/// no número escolhido limpa. Aparece
/// depois da série, quando a pessoa acabou de sentir o esforço.
struct EffortPicker: View {
    let valor: Int?
    let onEscolher: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            nivel
            // Com letra muito grande, dez números não cabem numa linha.
            if dynamicTypeSize.isAccessibilitySize {
                linha(1...5)
                linha(6...10)
            } else {
                linha(1...10)
            }
        }
        .padding([.horizontal, .top], Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.sm)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .sensoryFeedback(.selection, trigger: valor)
    }

    /// Um rosto só, que muda com o número. Sem escolha, explica as pontas.
    private var nivel: some View {
        let nivel = valor.map(EffortLevel.init(rpe:))
        return HStack(spacing: Theme.Spacing.md) {
            EffortFace(intensidade: nivel?.intensidade)
            VStack(alignment: .leading, spacing: 2) {
                Text("Como foi essa?")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textMuted)
                Text(nivel?.nome ?? String(localized: "1 leve, 10 máximo"))
                    .font(Theme.Typography.label)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.35), value: valor)
        .accessibilityElement()
        .accessibilityLabel("Como foi essa série? Opcional")
        .accessibilityValue(nivel?.nome ?? String(localized: "Sem resposta"))
    }

    /// Um pouco maior que a coluna, para o número respirar dentro dele.
    private var circulo: CGFloat { dynamicTypeSize.isAccessibilitySize ? 54 : 36 }

    private func linha(_ numeros: ClosedRange<Int>) -> some View {
        HStack(spacing: 0) {
            ForEach(numeros, id: \.self, content: botao)
        }
        // Aproveita a margem do cartão para dar mais largura aos números.
        .padding(.horizontal, -Theme.Spacing.sm)
    }

    private func botao(_ numero: Int) -> some View {
        let escolhido = valor == numero
        return Button {
            onEscolher(numero)
        } label: {
            Text("\(numero)")
                .font(Theme.Typography.scale)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(escolhido ? Theme.Colors.onPrimary : Theme.Colors.text)
                .frame(maxWidth: .infinity, minHeight: dynamicTypeSize.isAccessibilitySize ? 56 : 48)
                .background {
                    if escolhido {
                        Circle()
                            .fill(Theme.Colors.primary)
                            .frame(width: circulo, height: circulo)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Esforço \(numero) de 10")
        .accessibilityHint(escolhido ? String(localized: "Toque para limpar") : EffortLevel(rpe: numero).nome)
        .accessibilityAddTraits(escolhido ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var valor: Int? = 8
    EffortPicker(valor: valor) { valor = valor == $0 ? nil : $0 }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
