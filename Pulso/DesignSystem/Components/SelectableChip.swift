import SwiftUI

struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.Spacing.md)
                .background(
                    isSelected ? Theme.Colors.surfaceSelected : Theme.Colors.surface,
                    in: RoundedRectangle(cornerRadius: Theme.Radius.md)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.md)
                        .stroke(isSelected ? Theme.Colors.borderSelected : Theme.Colors.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.sm) {
        SelectableChip(title: "Ganho de massa", isSelected: true, action: {})
        SelectableChip(title: "Perda de peso", isSelected: false, action: {})
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Colors.background)
}
