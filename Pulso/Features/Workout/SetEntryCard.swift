import SwiftUI

/// Destaque do treino: a série que está sendo feita agora, com carga
/// e repetições já preenchidas e o botão de registrar.
struct SetEntryCard: View {
    let exercicio: Exercicio
    let numero: Int
    let onRegistrar: (Double, Int, Int?) -> Void

    private enum Campo: Hashable { case carga, repeticoes }

    @State private var entrada: SetEntry
    /// Evita registrar a mesma série duas vezes com um toque duplo.
    @State private var registrada = false
    @FocusState private var campo: Campo?

    init(
        exercicio: Exercicio,
        numero: Int,
        anterior: RegistroSerie?,
        onRegistrar: @escaping (Double, Int, Int?) -> Void
    ) {
        self.exercicio = exercicio
        self.numero = numero
        self.onRegistrar = onRegistrar
        _entrada = State(initialValue: SetEntry(exercicio: exercicio, anterior: anterior))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(spacing: Theme.Spacing.md) {
                    Text("SÉRIE \(numero) DE \(exercicio.series)")
                        .font(Theme.Typography.caption)
                        .tracking(Theme.Typography.captionTracking)
                    batimento
                }
                Text(exercicio.nome)
                    .font(Theme.Typography.title2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }

            HStack(spacing: Theme.Spacing.sm) {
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

            VStack(spacing: Theme.Spacing.xs) {
                PrimaryButton(title: tituloBotao, variant: .onPrimary, action: registrar)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                esforco
            }
        }
        .foregroundStyle(Theme.Colors.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding([.horizontal, .top], Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.sm)
        .background(Theme.Colors.primary, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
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

    /// O coração do treino, batendo enquanto a série está valendo.
    private var batimento: some View {
        PulseLine(beats: 1)
            .stroke(
                Theme.Colors.onPrimary.opacity(0.15),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
            )
            .overlay { PulseTrace(color: Theme.Colors.textOnDark, lineWidth: 3) }
            .frame(height: 32)
            .accessibilityHidden(true)
    }

    /// O RPE é opcional, então fica num menu e não ocupa o cartão.
    private var esforco: some View {
        Menu {
            Picker("Esforço de 1 a 10", selection: $entrada.rpe) {
                Text("Não informar").tag(Int?.none)
                ForEach(1...10, id: \.self) { Text("\($0)").tag(Int?.some($0)) }
            }
        } label: {
            Text(entrada.rpe.map { "Esforço \($0) de 10" } ?? "Anotar esforço")
                .font(Theme.Typography.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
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
        onRegistrar(carga, repeticoes, entrada.rpe)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: Theme.Spacing.lg) {
            SetEntryCard(
                exercicio: Treino.exemplo.exercicios[0],
                numero: 2, anterior: nil, onRegistrar: { _, _, _ in }
            )
            SetEntryCard(
                exercicio: Exercicio(
                    id: "p", ordem: 2, nome: "Prancha", series: 3, repsAlvo: "30-45s",
                    cargaAlvoKg: 0, descansoSegundos: 45, observacoes: nil
                ),
                numero: 1, anterior: nil, onRegistrar: { _, _, _ in }
            )
        }
        .padding(Theme.Spacing.lg)
    }
    .background(Theme.Colors.background)
}
