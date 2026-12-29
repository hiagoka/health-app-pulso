import SwiftUI

/// Dor ou lesão, nas palavras da pessoa. Opcional: sem texto, vale "não tenho".
struct StepDorView: View {
    private let onChange: (String?) -> Void

    @State private var texto: String
    @FocusState private var digitando: Bool

    init(dor: String?, onChange: @escaping (String?) -> Void) {
        _texto = State(initialValue: dor ?? "")
        self.onChange = onChange
    }

    var body: some View {
        OnboardingStepLayout(
            title: "Tem alguma dor ou lesão?",
            subtitle: "A IA evita os exercícios que forçam esse lugar. O que você escrever vai para ela sem nada que identifique você."
        ) {
            TextField(
                "Sua dor ou lesão",
                text: $texto,
                prompt: Text("Ex.: dor no ombro direito").foregroundStyle(Theme.Colors.textMuted),
                axis: .vertical
            )
            .lineLimit(3...6)
            .focused($digitando)
            .font(Theme.Typography.subtitle)
            .foregroundStyle(Theme.Colors.text)
            .tint(Theme.Colors.primary)
            .padding(Theme.Spacing.lg)
            .cardBackground()
            .contentShape(Rectangle())
            .onTapGesture { digitando = true }

            SelectableChip(title: String(localized: "Não tenho"), isSelected: OnboardingDraft.limparDor(texto) == nil) {
                texto = ""
                digitando = false
            }

            Text("O app não substitui um médico. Se a dor for forte, nova ou no peito, procure um antes de treinar.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Theme.Spacing.sm)
        }
        .onChange(of: texto) {
            if texto.count > OnboardingDraft.limiteDor { texto = String(texto.prefix(OnboardingDraft.limiteDor)) }
            onChange(OnboardingDraft.limparDor(texto))
        }
    }
}

#Preview("Com dor") {
    StepDorView(dor: "Dor no ombro direito", onChange: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}

#Preview("Sem dor") {
    StepDorView(dor: nil, onChange: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
