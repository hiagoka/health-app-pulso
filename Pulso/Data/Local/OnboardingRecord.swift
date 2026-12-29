import Foundation
import SwiftData

/// Linha única com as respostas do onboarding. Os valores ficam salvos como
/// texto (o `rawValue` do domínio) para o armazenamento não depender do
/// formato interno dos enums.
@Model
final class OnboardingRecord {
    var objetivo: String
    var nivel: String
    var diasDisponiveis: Int
    var equipamento: [String]
    /// Opcionais: registros gravados antes de eles existirem continuam legíveis.
    var pesoKg: Double?
    var dor: String?
    var updatedAt: Date

    init(from data: OnboardingData, updatedAt: Date = .now) {
        self.objetivo = data.objetivo.rawValue
        self.nivel = data.nivel.rawValue
        self.diasDisponiveis = data.diasDisponiveis
        self.equipamento = data.equipamento.map(\.rawValue)
        self.pesoKg = data.pesoKg
        self.dor = data.dor
        self.updatedAt = updatedAt
    }

    func update(from data: OnboardingData, updatedAt: Date = .now) {
        objetivo = data.objetivo.rawValue
        nivel = data.nivel.rawValue
        diasDisponiveis = data.diasDisponiveis
        equipamento = data.equipamento.map(\.rawValue)
        pesoKg = data.pesoKg
        dor = data.dor
        self.updatedAt = updatedAt
    }

    /// `nil` se algum valor salvo não existir mais no domínio.
    func toDomain() -> OnboardingData? {
        guard
            let objetivo = Objetivo(rawValue: objetivo),
            let nivel = Nivel(rawValue: nivel)
        else { return nil }
        let equipamentos = equipamento.compactMap(Equipamento.init(rawValue:))
        guard equipamentos.count == equipamento.count else { return nil }
        return OnboardingData(
            objetivo: objetivo,
            nivel: nivel,
            diasDisponiveis: diasDisponiveis,
            equipamento: equipamentos,
            pesoKg: pesoKg,
            dor: dor
        )
    }
}
