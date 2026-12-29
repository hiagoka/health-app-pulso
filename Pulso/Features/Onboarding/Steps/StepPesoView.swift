import SwiftUI

/// Única etapa opcional: vazia também vale.
struct StepPesoView: View {
    private let onChange: (Double?) -> Void

    @State private var texto: String
    @FocusState private var digitando: Bool

    init(pesoKg: Double?, onChange: @escaping (Double?) -> Void) {
        _texto = State(initialValue: pesoKg?.formatted() ?? "")
        self.onChange = onChange
    }

    var body: some View {
        OnboardingStepLayout(
            title: "Quanto você pesa?",
            subtitle: "Opcional. Ajuda a IA a escolher as cargas do começo, e vai para ela sem nada que identifique você."
        ) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                TextField(text: $texto, prompt: Text(verbatim: "0").foregroundStyle(Theme.Colors.textFaint)) {
                    Text("Peso em kg")
                }
                .keyboardType(.decimalPad)
                .focused($digitando)
                .font(Theme.Typography.timer)
                .foregroundStyle(Theme.Colors.text)
                .tint(Theme.Colors.primary)
                .minimumScaleFactor(0.5)
                Text("kg")
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(Theme.Spacing.lg)
            .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.xl))
            .contentShape(Rectangle())
            .onTapGesture { digitando = true }
        }
        .onChange(of: texto) { onChange(Self.valor(texto)) }
    }

    /// Aceita vírgula ou ponto: o teclado segue a região do aparelho.
    static func valor(_ texto: String) -> Double? {
        Double(texto.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }
}

#Preview {
    StepPesoView(pesoKg: 82.5, onChange: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
