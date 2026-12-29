import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    private(set) var draft = OnboardingDraft()
    private(set) var currentStep: OnboardingStep = .objetivo
    private(set) var isSaving = false
    var path: [OnboardingRoute] = []
    var errorMessage: String?

    private let repository: any OnboardingRepository
    private let onCompleted: @MainActor (OnboardingData) -> Void

    init(
        repository: any OnboardingRepository,
        onCompleted: @escaping @MainActor (OnboardingData) -> Void = { _ in }
    ) {
        self.repository = repository
        self.onCompleted = onCompleted
    }

    var canContinue: Bool { draft.validate(currentStep) == nil }
    var canGoBack: Bool { !currentStep.isFirst }

    func selectObjetivo(_ objetivo: Objetivo) {
        draft.objetivo = objetivo
        errorMessage = nil
    }

    func selectNivel(_ nivel: Nivel) {
        draft.nivel = nivel
        errorMessage = nil
    }

    func selectDias(_ dias: Int) {
        draft.diasDisponiveis = dias
        errorMessage = nil
    }

    func toggleEquipamento(_ item: Equipamento) {
        draft.alternar(item)
        errorMessage = nil
    }

    func informarPeso(_ pesoKg: Double?) {
        draft.pesoKg = pesoKg
        errorMessage = nil
    }

    func informarDor(_ dor: String?) {
        draft.dor = dor
        errorMessage = nil
    }

    /// Avança uma etapa. Na última, abre a tela de confirmação.
    func advance() {
        if let error = draft.validate(currentStep) {
            errorMessage = error.errorDescription
            return
        }
        errorMessage = nil
        if let next = currentStep.next {
            currentStep = next
        } else {
            path.append(.confirmation)
        }
    }

    /// Volta uma etapa. As respostas continuam no rascunho.
    func back() {
        errorMessage = nil
        if let previous = currentStep.previous {
            currentStep = previous
        }
    }

    /// Salva as respostas localmente e avisa que o onboarding terminou.
    func confirm() async {
        guard !isSaving else { return }
        guard let data = draft.complete() else {
            errorMessage = OnboardingStep.allCases
                .lazy.compactMap { self.draft.validate($0) }.first?.errorDescription
            return
        }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await repository.save(data)
            onCompleted(data)
        } catch {
            errorMessage = String(localized: "Não foi possível salvar suas respostas. Tente de novo.")
        }
    }
}
