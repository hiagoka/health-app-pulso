import SwiftUI

/// Uma mudança proposta: o exercício e o valor novo, com o antigo apagado.
struct AdjustmentRow: View {
    let mudanca: MudancaExercicio

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            colunas {
                VStack(alignment: .leading, spacing: 2) {
                    Text(mudanca.nome)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.text)
                    if case .troca(let anterior) = mudanca.tipo {
                        Text("no lugar de \(anterior)")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

                if let valores {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                        Text(valores.antes)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .accessibilityLabel("de \(valores.antes)")
                        Text(valores.depois)
                            .font(Theme.Typography.title3)
                            .foregroundStyle(Theme.Colors.text)
                            .accessibilityLabel("para \(valores.depois)")
                    }
                    .lineLimit(1)
                    .fixedSize()
                }
            }
            .padding(.vertical, Theme.Spacing.md)
            Rectangle()
                .fill(Theme.Colors.border)
                .frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var colunas: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.xs))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.md))
    }

    private var valores: (antes: String, depois: String)? {
        switch mudanca.tipo {
        case .troca: nil
        case .carga(let de, let para): (de.formatted(), "\(para.formatted()) kg")
        case .series(let de, let para): ("\(de)", para == 1 ? String(localized: "1 série") : String(localized: "\(para) séries"))
        case .repeticoes(let de, let para): (de, para)
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        AdjustmentRow(mudanca: MudancaExercicio(id: "1", nome: "Supino reto com halteres", tipo: .carga(de: 24, para: 25)))
        AdjustmentRow(mudanca: MudancaExercicio(id: "2", nome: "Elevação frontal", tipo: .troca(anterior: "Elevação lateral")))
        AdjustmentRow(mudanca: MudancaExercicio(id: "3", nome: "Prancha", tipo: .repeticoes(de: "30-45s", para: "35-50s")))
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
