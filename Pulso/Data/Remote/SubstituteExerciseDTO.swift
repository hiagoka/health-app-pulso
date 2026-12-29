import Foundation

/// Corpo do `POST substitute-exercise`. Espelha `domain/substituteRequest.ts`
/// da Edge Function (`supabase/functions/substitute-exercise`).
struct SubstituteExerciseRequestDTO: Encodable, Sendable {
    var exercise: ExerciseDTO
    var dayFocus: String
    var otherExercises: [String]
    var equipment: [String]
    var goal: String
    var level: String
    var reason: String?
    /// A dor ou lesão do perfil.
    var dor: String?
}

extension SubstituteExerciseRequestDTO {
    init(
        plano: Plano, treino: Treino, exercicio: Exercicio, equipamento: [Equipamento], motivo: String?, dor: String? = nil
    ) {
        // O mesmo mapeamento do plano: o `id` do exercício não vai (é só do app).
        let dto = TrainingPlanDTO(plano: Plano(
            versao: plano.versao, status: plano.status, geradoEm: plano.geradoEm, objetivo: plano.objetivo,
            nivel: plano.nivel, diasPorSemana: plano.diasPorSemana,
            treinos: [Treino(diaIndex: treino.diaIndex, foco: treino.foco, exercicios: [exercicio])]
        ))
        self.init(
            exercise: dto.days[0].exercises[0],
            dayFocus: treino.foco,
            otherExercises: treino.exercicios.filter { $0.id != exercicio.id }.map(\.nome),
            equipment: equipamento.map(\.rawValue),
            goal: plano.objetivo.rawValue,
            level: plano.nivel.rawValue,
            reason: motivo,
            dor: dor
        )
    }
}

/// Resposta 200 do `substitute-exercise`: o exercício novo, na posição do original.
struct SubstituteExerciseResponseDTO: Decodable, Sendable {
    var exercise: ExerciseDTO
    var meta: SubstituteExerciseMetaDTO
}

struct SubstituteExerciseMetaDTO: Decodable, Sendable {
    var retries: Int
    var latencyMs: Int
}
