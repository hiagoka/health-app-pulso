import SwiftUI

struct RootView: View {
    @Environment(AppContainer.self) private var container
    @State private var status: Status = .loading

    private enum Status {
        case loading
        case needsOnboarding
        case completed
    }

    var body: some View {
        Group {
            switch status {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.Colors.background)
            case .needsOnboarding:
                OnboardingFlowView(repository: container.onboardingRepository) { _ in
                    status = .completed
                }
            case .completed:
                HomePlaceholderView()
            }
        }
        .task { await loadStatus() }
    }

    /// Sem respostas salvas, ou com um registro inválido, o usuário refaz o onboarding.
    private func loadStatus() async {
        let saved = try? await container.onboardingRepository.load()
        status = saved == nil ? .needsOnboarding : .completed
    }
}

#Preview("Sem onboarding") {
    RootView()
        .environment(AppContainer.preview())
}

#Preview("Onboarding concluído") {
    RootView()
        .environment(AppContainer.preview(onboarding: OnboardingData(
            objetivo: .forca, nivel: .iniciante, diasDisponiveis: 3, equipamento: [.nenhum]
        )))
}
