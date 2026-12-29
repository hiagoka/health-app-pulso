import Foundation

/// Espelha byte a byte o JSON que `supabase/functions/generate-plan` devolve
/// (ver `handler.ts` e `domain/plan.ts` da função). DTOs ficam separados do
/// Domain de propósito: o contrato de rede pode evoluir (campos opcionais,
/// `generatedAt` como string) sem que `Plano`/`Treino`/`Exercicio` mudem.
struct GeneratePlanResponseDTO: Decodable, Sendable {
    var plan: TrainingPlanDTO
    var meta: GeneratePlanMetaDTO
}

struct GeneratePlanMetaDTO: Decodable, Sendable {
    var fallbackUsed: Bool
    /// Ausente em `adjust-plan`, que usa a mesma resposta.
    var savedPlanReturned: Bool?
    /// Só em `adjust-plan`: o comentário falava de dor.
    var painReported: Bool?
    var retries: Int
    var latencyMs: Int
}

struct TrainingPlanDTO: Codable, Sendable {
    var version: Int
    var status: String
    /// ISO 8601, com ou sem milissegundos — ver `ISO8601DateParser`.
    var generatedAt: String
    var goal: String
    var level: String
    var daysPerWeek: Int
    var days: [PlanDayDTO]
}

struct PlanDayDTO: Codable, Sendable {
    var dayIndex: Int
    var focus: String
    var exercises: [ExerciseDTO]
}

struct ExerciseDTO: Codable, Sendable {
    /// A IA nunca devolve id — atribuído aqui na camada de Data, ao mapear
    /// para `Exercicio` (mesma convenção do Bloco B em TypeScript).
    var id: String?
    var order: Int
    var name: String
    var sets: Int
    var reps: String
    var loadKg: Double
    var restSeconds: Double?
    var notes: String?
    var paused: Bool?
}
