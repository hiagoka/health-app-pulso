import SwiftUI

/// Destaque do treino: a série que está sendo feita agora, com carga,
/// repetições e esforço, e o botão de registrar.
struct SetEntryCard: View {
    let exercicio: Exercicio
    /// Posição do exercício no treino, a partir de 1.
    let posicao: Int
    let totalExercicios: Int
    let numero: Int
    let onRegistrar: (Double, Int, Int?) -> Void

    private enum Campo: Hashable { case carga, repeticoes }

    @State private var entrada: SetEntry
    /// Evita registrar a mesma série duas vezes com um toque duplo.
    @State private var registrada = false
    @FocusState private var campo: Campo?

    init(
        exercicio: Exercicio,
        posicao: Int,
        totalExercicios: Int,
        numero: Int,
        onRegistrar: @escaping (Double, Int, Int?) -> Void
    ) {
        self.exercicio = exercicio
        self.posicao = posicao
        self.totalExercicios = totalExercicios
        self.numero = numero
        self.onRegistrar = onRegistrar
        _entrada = State(initialValue: SetEntry(exercicio: exercicio))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            cabecalho

            VStack(spacing: Theme.Spacing.sm) {
                SetStepper(
                    texto: $entrada.cargaText,
                    rotulo: "carga em kg",
                    sugestao: "0",
                    substituto: entrada.cargaKg == 0 ? "Peso do corpo" : nil,
                    teclado: .decimalPad,
                    emEdicao: campo == .carga,
                    onEditar: { campo = .carga },
                    onDiminuir: { entrada.diminuirCarga() },
                    onAumentar: { entrada.aumentarCarga() }
                )
                .focused($campo, equals: .carga)

                SetStepper(
                    texto: $entrada.repeticoesText,
                    rotulo: exercicio.alvoEmSegundos ? "segundos" : "repetições",
                    sugestao: exercicio.repsAlvo,
                    teclado: .numberPad,
                    emEdicao: campo == .repeticoes,
                    onEditar: { campo = .repeticoes },
                    onDiminuir: { entrada.diminuirRepeticoes() },
                    onAumentar: { entrada.aumentarRepeticoes() }
                )
                .focused($campo, equals: .repeticoes)
            }

            esforco

            PrimaryButton(title: tituloBotao, variant: .onPrimary, action: registrar)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.primary, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Pronto") { campo = nil }
            }
        }
    }

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("EXERCÍCIO \(posicao) DE \(totalExercicios)")
                .font(Theme.Typography.caption)
                .tracking(Theme.Typography.captionTracking)
            Text(exercicio.nome)
                .font(Theme.Typography.title2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Série \(numero) de \(exercicio.series) · alvo \(exercicio.repsAlvo) · \(exercicio.cargaDisplay)")
                .font(Theme.Typography.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var esforco: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Esforço de 1 a 10 (RPE), opcional")
                .font(Theme.Typography.subheadline)
            Grid(horizontalSpacing: Theme.Spacing.sm, verticalSpacing: Theme.Spacing.sm) {
                GridRow { ForEach(1...5, id: \.self, content: botaoRPE) }
                GridRow { ForEach(6...10, id: \.self, content: botaoRPE) }
            }
        }
    }

    private func botaoRPE(_ valor: Int) -> some View {
        let escolhido = entrada.rpe == valor
        return Button {
            entrada.alternarRPE(valor)
        } label: {
            Text("\(valor)")
                .font(Theme.Typography.label)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .foregroundStyle(escolhido ? Theme.Colors.textOnDark : Theme.Colors.onPrimary)
                .background(
                    escolhido ? Theme.Colors.onPrimary : Theme.Colors.onPrimary.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.sm)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Esforço \(valor)")
        .accessibilityAddTraits(escolhido ? .isSelected : [])
    }

    private var tituloBotao: LocalizedStringKey {
        if entrada.cargaKg == nil { return "Informar carga" }
        if entrada.repeticoes == nil {
            return exercicio.alvoEmSegundos ? "Informar segundos" : "Informar repetições"
        }
        return "Registrar série \(numero)"
    }

    /// Com um campo faltando, o botão leva até ele em vez de ficar desativado.
    private func registrar() {
        guard let carga = entrada.cargaKg else {
            campo = .carga
            return
        }
        guard let repeticoes = entrada.repeticoes else {
            campo = .repeticoes
            return
        }
        guard !registrada else { return }
        registrada = true
        campo = nil
        onRegistrar(carga, repeticoes, entrada.rpe)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Theme.Spacing.lg) {
            SetEntryCard(
                exercicio: Treino.exemplo.exercicios[0],
                posicao: 1, totalExercicios: 2, numero: 2, onRegistrar: { _, _, _ in }
            )
            SetEntryCard(
                exercicio: Exercicio(
                    id: "p", ordem: 2, nome: "Prancha", series: 3, repsAlvo: "30-45s",
                    cargaAlvoKg: 0, descansoSegundos: 45, observacoes: nil
                ),
                posicao: 2, totalExercicios: 2, numero: 1, onRegistrar: { _, _, _ in }
            )
        }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
