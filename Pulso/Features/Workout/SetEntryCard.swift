import SwiftUI

/// Destaque do treino: a série que está sendo feita agora, com carga
/// e repetições já preenchidas e o botão de registrar.
struct SetEntryCard<Acao: View>: View {
    let exercicio: Exercicio
    let numero: Int
    let onRegistrar: (Double, Int) -> Void
    /// No canto de cima, ao lado do número da série.
    private let acao: Acao

    private enum Campo: Hashable { case carga, repeticoes }

    @State private var entrada: SetEntry
    /// Evita registrar a mesma série duas vezes com um toque duplo.
    @State private var registrada = false
    @FocusState private var campo: Campo?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        exercicio: Exercicio,
        numero: Int,
        anterior: RegistroSerie?,
        cargaAceita: Double? = nil,
        onRegistrar: @escaping (Double, Int) -> Void,
        @ViewBuilder acao: () -> Acao
    ) {
        self.exercicio = exercicio
        self.numero = numero
        self.onRegistrar = onRegistrar
        self.acao = acao()
        _entrada = State(initialValue: SetEntry(exercicio: exercicio, anterior: anterior, cargaAceita: cargaAceita))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(spacing: Theme.Spacing.sm) {
                    Text("SÉRIE \(numero) DE \(exercicio.series)")
                        .font(Theme.Typography.caption)
                        .tracking(Theme.Typography.captionTracking)
                    Spacer(minLength: 0)
                    acao
                }
                Text(exercicio.nome)
                    .font(Theme.Typography.title2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }

            numeros {
                SetNumberField(
                    texto: $entrada.cargaText,
                    // Carga zero é a convenção do backend para peso corporal.
                    rotulo: exercicio.cargaAlvoKg == 0 ? "kg extra" : "kg",
                    nome: "Carga em kg",
                    teclado: .decimalPad
                )
                    .focused($campo, equals: .carga)
                    .onTapGesture { campo = .carga }
                SetNumberField(
                    texto: $entrada.repeticoesText,
                    rotulo: exercicio.alvoEmSegundos ? "segundos" : "repetições",
                    nome: exercicio.alvoEmSegundos ? "Segundos" : "Repetições",
                    teclado: .numberPad
                )
                .focused($campo, equals: .repeticoes)
                .onTapGesture { campo = .repeticoes }
            }

            PrimaryButton(title: tituloBotao, variant: .onPrimary, action: registrar)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background { PulseBackdrop() }
        .background(Theme.Colors.primary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl))
        .cardBackground(Theme.Colors.primary)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Diminuir", systemImage: "minus") {
                    if campo == .carga { entrada.diminuirCarga() } else { entrada.diminuirRepeticoes() }
                }
                Button("Aumentar", systemImage: "plus") {
                    if campo == .carga { entrada.aumentarCarga() } else { entrada.aumentarRepeticoes() }
                }
                Spacer()
                Button("Pronto") { campo = nil }
            }
        }
    }

    /// Lado a lado, ou empilhados quando a letra é muito grande.
    private var numeros: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Spacing.sm))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.sm))
    }

    private var tituloBotao: LocalizedStringKey {
        if entrada.cargaKg == nil { return "Informar carga" }
        if entrada.repeticoes == nil {
            return exercicio.alvoEmSegundos ? "Informar segundos" : "Informar repetições"
        }
        return "Registrar série"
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
        onRegistrar(carga, repeticoes)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Theme.Spacing.lg) {
            SetEntryCard(
                exercicio: Treino.exemplo.exercicios[0],
                numero: 2, anterior: nil, onRegistrar: { _, _ in }, acao: { Text("Trocar") }
            )
            SetEntryCard(
                exercicio: Exercicio(
                    id: "p", ordem: 2, nome: "Prancha", series: 3, repsAlvo: "30-45s",
                    cargaAlvoKg: 0, descansoSegundos: 45, observacoes: nil
                ),
                numero: 1, anterior: nil, onRegistrar: { _, _ in }, acao: {}
            )
        }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
