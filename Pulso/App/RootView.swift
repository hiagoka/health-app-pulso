import SwiftUI

struct RootView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.sm) {
                Text("Pulso")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.text)
                Text("Seu personal trainer adaptativo")
                    .font(Theme.Typography.subtitle)
                    .foregroundStyle(Theme.Colors.textMuted)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.background)
        }
    }
}

#Preview {
    RootView()
        .environment(AppContainer.preview())
}
