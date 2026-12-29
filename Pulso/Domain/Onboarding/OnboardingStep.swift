/// Etapas do onboarding, na ordem em que aparecem no wizard.
enum OnboardingStep: Int, CaseIterable {
    case objetivo
    case nivel
    case diasDisponiveis
    case equipamento
    case peso
    case dor

    /// Posição da etapa, começando em 0.
    var index: Int { rawValue }
    var isFirst: Bool { self == Self.allCases.first }
    var isLast: Bool { self == Self.allCases.last }

    var next: OnboardingStep? { Self(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { Self(rawValue: rawValue - 1) }
}
