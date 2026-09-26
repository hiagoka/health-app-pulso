/// Respostas parciais do onboarding. Cada campo é opcional até o usuário
/// responder a etapa. A validação é pura: não toca em UI nem em persistência.
struct OnboardingDraft: Equatable {
    static let diasPermitidos = 1...7

    var objetivo: Objetivo?
    var nivel: Nivel?
    var diasDisponiveis: Int?
    var equipamento: [Equipamento] = []

    /// Devolve o erro da etapa, ou `nil` se a resposta dela for válida.
    func validate(_ step: OnboardingStep) -> OnboardingValidationError? {
        switch step {
        case .objetivo:
            objetivo == nil ? .objetivoNaoSelecionado : nil
        case .nivel:
            nivel == nil ? .nivelNaoSelecionado : nil
        case .diasDisponiveis:
            validateDias()
        case .equipamento:
            equipamento.isEmpty ? .equipamentoVazio : nil
        }
    }

    /// `OnboardingData` completo, ou `nil` se alguma etapa ainda for inválida.
    func complete() -> OnboardingData? {
        guard
            OnboardingStep.allCases.allSatisfy({ validate($0) == nil }),
            let objetivo, let nivel, let diasDisponiveis
        else { return nil }
        return OnboardingData(
            objetivo: objetivo,
            nivel: nivel,
            diasDisponiveis: diasDisponiveis,
            equipamento: equipamento
        )
    }

    private func validateDias() -> OnboardingValidationError? {
        guard let diasDisponiveis else { return .diasNaoSelecionado }
        if diasDisponiveis < Self.diasPermitidos.lowerBound { return .diasAbaixoDoMinimo }
        if diasDisponiveis > Self.diasPermitidos.upperBound { return .diasAcimaDoMaximo }
        return nil
    }
}
