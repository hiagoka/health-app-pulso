import SwiftUI

struct StepObjetivoView: View {
    let selected: Objetivo?
    let onSelect: (Objetivo) -> Void

    var body: some View {
        OnboardingStepLayout(
            title: "Qual é o seu objetivo?",
            subtitle: "Isso guia o tipo de treino que vamos montar pra você."
        ) {
            ForEach(Objetivo.allCases, id: \.self) { objetivo in
                SelectableChip(
                    title: objetivo.displayName,
                    subtitle: objetivo.subtitle,
                    systemImage: objetivo.systemImage,
                    isSelected: selected == objetivo
                ) { onSelect(objetivo) }
            }
        }
    }
}

#Preview {
    StepObjetivoView(selected: .forca, onSelect: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
