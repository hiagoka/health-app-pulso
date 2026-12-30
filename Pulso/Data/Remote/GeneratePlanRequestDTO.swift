/// Corpo do `POST generate-plan`: as respostas do onboarding e, junto delas, os
/// pesos que a pessoa já usou. Espelha `OnboardingSchema` da Edge Function.
struct GeneratePlanRequestDTO: Encodable, Sendable {
    /// O mesmo limite do servidor.
    static let maximoDeCargas = 40

    var onboarding: OnboardingData
    var historico: [CargaUsadaDTO]

    init(onboarding: OnboardingData, cargas: [CargaUsada]) {
        self.onboarding = onboarding
        historico = cargas.prefix(Self.maximoDeCargas).map(CargaUsadaDTO.init)
    }

    private enum CodingKeys: String, CodingKey {
        case historico
    }

    func encode(to encoder: any Encoder) throws {
        try onboarding.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(historico, forKey: .historico)
    }
}

struct CargaUsadaDTO: Encodable, Sendable {
    var nome: String
    var cargaKg: Double
    var repeticoes: Int

    init(_ carga: CargaUsada) {
        nome = carga.nome
        cargaKg = carga.cargaKg
        repeticoes = carga.repeticoes
    }
}
