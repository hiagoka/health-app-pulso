import SwiftUI

struct StepNivelView: View {
    let selected: Nivel?
    let onSelect: (Nivel) -> Void

    var body: some View {
        OnboardingStepLayout(
            title: "Qual é o seu nível?",
            subtitle: "Seja honesto, isso ajusta a intensidade do plano."
        ) {
            ForEach(Nivel.allCases, id: \.self) { nivel in
                SelectableChip(
                    title: nivel.displayName,
                    subtitle: nivel.subtitle,
                    isSelected: selected == nivel
                ) { onSelect(nivel) }
            }
        }
    }
}

#Preview {
    StepNivelView(selected: nil, onSelect: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
