struct OnboardingData: Codable, Equatable {
    var objetivo: Objetivo
    var nivel: Nivel
    var diasDisponiveis: Int // 1...7
    var equipamento: [Equipamento] // mínimo 1
    /// Opcional: ajuda a IA a escolher as cargas do começo.
    var pesoKg: Double?
    /// Dor ou lesão, nas palavras da pessoa. `nil` quando ela não tem.
    var dor: String?
}
