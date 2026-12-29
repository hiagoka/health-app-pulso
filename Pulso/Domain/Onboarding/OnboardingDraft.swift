/// Respostas parciais do onboarding. Cada campo é opcional até o usuário
/// responder a etapa. A validação é pura: não toca em UI nem em persistência.
struct OnboardingDraft: Equatable {
    static let diasPermitidos = 1...7
    /// Os mesmos limites do `generate-plan`.
    static let pesoPermitido = 30.0...250.0

    var objetivo: Objetivo?
    var nivel: Nivel?
    var diasDisponiveis: Int?
    var equipamento: [Equipamento] = []
    /// A única resposta opcional.
    var pesoKg: Double?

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
        case .peso:
            pesoKg.map(Self.pesoPermitido.contains) == false ? .pesoForaDoLimite : nil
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
            equipamento: equipamento,
            pesoKg: pesoKg
        )
    }

    private func validateDias() -> OnboardingValidationError? {
        guard let diasDisponiveis else { return .diasNaoSelecionado }
        if diasDisponiveis < Self.diasPermitidos.lowerBound { return .diasAbaixoDoMinimo }
        if diasDisponiveis > Self.diasPermitidos.upperBound { return .diasAcimaDoMaximo }
        return nil
    }
}

extension OnboardingDraft {
    /// Rascunho para editar respostas já dadas.
    init(_ data: OnboardingData) {
        self.init(
            objetivo: data.objetivo, nivel: data.nivel, diasDisponiveis: data.diasDisponiveis,
            equipamento: data.equipamento, pesoKg: data.pesoKg
        )
    }

    /// Marca ou desmarca um equipamento.
    mutating func alternar(_ item: Equipamento) {
        if let index = equipamento.firstIndex(of: item) {
            equipamento.remove(at: index)
        } else {
            equipamento.append(item)
        }
    }
}
