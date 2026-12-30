import SwiftUI

/// Sheet para dizer em quais dias da semana a pessoa treina.
struct TrainingDaysView: View {
    /// Um dia para cada treino do plano.
    let quantidade: Int
    let onSalvar: (Set<DiaSemana>) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var escolhidos: Set<DiaSemana>

    init(quantidade: Int, atuais: Set<DiaSemana>, onSalvar: @escaping (Set<DiaSemana>) -> Void) {
        self.quantidade = quantidade
        self.onSalvar = onSalvar
        // Se o plano mudou de tamanho, começa do zero.
        _escolhidos = State(initialValue: atuais.count == quantidade ? atuais : [])
    }

    private var completo: Bool { escolhidos.count == quantidade }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Em quais dias você treina?")
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(quantidade == 1
                        ? "Escolha 1 dia para o seu treino."
                        : "Escolha \(quantidade) dias. Os treinos entram neles na ordem da sua lista.")
                        .font(Theme.Typography.subtitle)
                        .foregroundStyle(Theme.Colors.textMuted)
                }
                HStack(spacing: Theme.Spacing.xs) {
                    ForEach(DiaSemana.emOrdem(), id: \.self, content: botao)
                }
                Text("\(escolhidos.count) de \(quantidade)")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(completo ? Theme.Colors.success : Theme.Colors.textMuted)
                    .contentTransition(.numericText())
                    .frame(maxWidth: .infinity)
                PrimaryButton(title: "Salvar") {
                    onSalvar(escolhidos)
                    dismiss()
                }
                .disabled(!completo)
            }
            .padding(Theme.Spacing.lg)
        }
        .background(Theme.Colors.background)
        .animation(.snappy, value: escolhidos)
        .sensoryFeedback(.selection, trigger: escolhidos)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func botao(_ dia: DiaSemana) -> some View {
        let escolhido = escolhidos.contains(dia)
        return Button {
            if escolhido { escolhidos.remove(dia) } else { escolhidos.insert(dia) }
        } label: {
            Text(dia.curto)
                .font(Theme.Typography.label)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(escolhido ? Theme.Colors.onPrimary : Theme.Colors.text)
                .frame(maxWidth: .infinity, minHeight: 56)
                .cardBackground(escolhido ? Theme.Colors.primary : Theme.Colors.surface, radius: Theme.Radius.md)
        }
        .buttonStyle(PressableButtonStyle())
        // Com todos escolhidos, é preciso tirar um antes de pôr outro.
        .disabled(completo && !escolhido)
        .opacity(completo && !escolhido ? 0.5 : 1)
        .accessibilityLabel(dia.nome)
        .accessibilityAddTraits(escolhido ? .isSelected : [])
    }
}

#Preview {
    TrainingDaysView(quantidade: 4, atuais: [.segunda, .terca, .quinta], onSalvar: { _ in })
}
