import SwiftUI

/// Única etapa de múltipla escolha.
struct StepEquipamentoView: View {
    let selected: [Equipamento]
    let onToggle: (Equipamento) -> Void

    var body: some View {
        OnboardingStepLayout(
            title: "Quais equipamentos você tem?",
            subtitle: "Selecione todos que estiverem disponíveis."
        ) {
            ForEach(Equipamento.allCases, id: \.self) { item in
                SelectableChip(
                    title: item.displayName,
                    systemImage: item.systemImage,
                    isSelected: selected.contains(item)
                ) { onToggle(item) }
            }
        }
    }
}

#Preview {
    StepEquipamentoView(selected: [.halteres, .kettlebell], onToggle: { _ in })
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.background)
}
