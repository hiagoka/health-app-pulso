import SwiftUI

/// Os treinos que faltam, para arrastar pela alça até a ordem desejada. O
/// primeiro é o próximo. O fundo é de quem a agrupa.
struct WeekOrderList: View {
    @Binding var treinos: [Treino]
    /// Com um treino em andamento, o primeiro da lista não é o próximo.
    var marcaProximo = true
    /// Em que dia da semana cai cada treino, na ordem que está sendo montada.
    var quando: (Treino) -> String? = { _ in nil }

    @GestureState private var arrastando: Int?
    /// Onde a linha está em relação ao lugar dela na lista.
    @State private var deslocamento: CGFloat = 0
    /// Quanto do arrasto já virou troca de lugar.
    @State private var trocado: CGFloat = 0
    @State private var alturas: [Int: CGFloat] = [:]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(treinos.enumerated()), id: \.element.id) { indice, treino in
                linha(treino, indice: indice)
                    .background { medidor(treino) }
                    .background(arrastando == treino.id ? Theme.Colors.surfaceElevated : .clear)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg))
                    .offset(y: arrastando == treino.id ? deslocamento : 0)
                    .zIndex(arrastando == treino.id ? 1 : 0)
            }
        }
        .sensoryFeedback(.selection, trigger: treinos.map(\.id))
        // Vale também quando o sistema interrompe o arrasto.
        .onChange(of: arrastando) { _, atual in
            guard atual == nil else { return }
            deslocamento = 0
            trocado = 0
        }
        .animation(.snappy, value: arrastando)
    }

    private func linha(_ treino: Treino, indice: Int) -> some View {
        let proximo = marcaProximo && indice == 0
        return HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(treino.foco)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.text)
                Text(detalhe(treino, proximo: proximo))
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(proximo ? Theme.Colors.primaryText : Theme.Colors.textMuted)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.Colors.textMuted)
                .frame(width: 56, height: 56)
                .contentShape(Rectangle())
                .highPriorityGesture(arrasto(treino))
                .accessibilityIdentifier("alca-\(treino.diaIndex)")
        }
        .padding(.leading, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(indice + 1) de \(treinos.count)")
        .accessibilityAction(named: "Mover para cima") { mover(indice, para: indice - 1) }
        .accessibilityAction(named: "Mover para baixo") { mover(indice, para: indice + 1) }
    }

    private func detalhe(_ treino: Treino, proximo: Bool) -> String {
        let quando = quando(treino)
        guard proximo else { return quando ?? treino.resumoDisplay }
        return [String(localized: "Próximo treino"), quando].compactMap(\.self).joined(separator: " · ")
    }

    private func medidor(_ treino: Treino) -> some View {
        GeometryReader { geometria in
            Color.clear
                .onAppear { alturas[treino.id] = geometria.size.height }
                .onChange(of: geometria.size.height) { _, altura in alturas[treino.id] = altura }
        }
    }

    private func arrasto(_ treino: Treino) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($arrastando) { _, atual, _ in atual = treino.id }
            .onChanged { valor in
                deslocamento = valor.translation.height - trocado
                trocarDeLugar(treino)
            }
    }

    /// Passou da metade da vizinha: troca com ela, e a linha segue no dedo.
    private func trocarDeLugar(_ treino: Treino) {
        guard let indice = treinos.firstIndex(where: { $0.id == treino.id }) else { return }
        let desce = deslocamento > 0
        let vizinha = desce ? indice + 1 : indice - 1
        guard treinos.indices.contains(vizinha), let altura = alturas[treinos[vizinha].id],
              abs(deslocamento) > altura / 2
        else { return }
        withAnimation(.snappy) {
            treinos.swapAt(indice, vizinha)
            trocado += desce ? altura : -altura
            deslocamento -= desce ? altura : -altura
        }
    }

    private func mover(_ indice: Int, para destino: Int) {
        guard treinos.indices.contains(destino) else { return }
        withAnimation(.snappy) { treinos.swapAt(indice, destino) }
    }
}

#Preview {
    @Previewable @State var treinos = Plano.exemplo.treinos
    WeekOrderList(treinos: $treinos)
        .cardBackground()
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
