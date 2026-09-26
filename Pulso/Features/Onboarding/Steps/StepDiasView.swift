import SwiftUI

struct StepDiasView: View {
    let selected: Int?
    let onSelect: (Int) -> Void

    var body: some View {
        OnboardingStepLayout(
            title: "Quantos dias por semana?",
            subtitle: "Quantos dias você consegue treinar de forma consistente."
        ) {
            ForEach(Array(OnboardingDraft.diasPermitidos), id: \.self) { dias in
                SelectableChip(
                    title: OnboardingDraft.diasDisplayName(dias),
                    isSelected: selected == dias
                ) { onSelect(dias) }
            }
        }
    }
}

#Preview {
    StepDiasView(selected: 3, onSelect: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
