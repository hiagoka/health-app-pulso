struct OnboardingData: Codable, Equatable {
    var objetivo: Objetivo
    var nivel: Nivel
    var diasDisponiveis: Int // 1...7
    var equipamento: [Equipamento] // mínimo 1
}
