import SwiftUI

/// Wizard de 4 etapas mais a tela de confirmação, num `NavigationStack` com
/// rotas tipadas.
struct OnboardingFlowView: View {
    @State private var viewModel: OnboardingViewModel

    init(
        repository: any OnboardingRepository,
        onCompleted: @escaping @MainActor (OnboardingData) -> Void = { _ in }
    ) {
        _viewModel = State(
            initialValue: OnboardingViewModel(repository: repository, onCompleted: onCompleted)
        )
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack(path: $viewModel.path) {
            OnboardingWizardView(viewModel: viewModel)
                .navigationDestination(for: OnboardingRoute.self) { route in
                    switch route {
                    case .confirmation:
                        OnboardingConfirmationView(viewModel: viewModel)
                    }
                }
        }
    }
}

#Preview {
    OnboardingFlowView(repository: MockOnboardingRepository())
}
