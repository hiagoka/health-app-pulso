import Foundation

/// Corpo do `POST substitute-exercise`. Espelha `domain/substituteRequest.ts`
/// da Edge Function (`supabase/functions/substitute-exercise`).
struct SubstituteExerciseRequestDTO: Encodable, Sendable {
    var exercise: ExerciseDTO
    var dayFocus: String
    var otherExercises: [String]
    /// Opções que o usuário já viu e não quis.
    var seen: [String]?
    var equipment: [String]
    var goal: String
    var level: String
    var reason: String?
    /// A dor ou lesão do perfil.
    var dor: String?
    /// O peso do corpo e os já usados limitam a carga das opções.
    var pesoKg: Double?
    var historico: [CargaUsadaDTO]
}

extension SubstituteExerciseRequestDTO {
    /// Mesmo limite do schema do servidor (`MAX_SEEN`).
    static let limiteJaVistas = 40

    init(
        plano: Plano, treino: Treino, exercicio: Exercicio, equipamento: [Equipamento], motivo: String?,
        jaVistas: [String] = [], dor: String? = nil, pesoKg: Double? = nil, cargas: [CargaUsada] = []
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
            seen: jaVistas.isEmpty ? nil : Array(jaVistas.suffix(Self.limiteJaVistas)),
            equipment: equipamento.map(\.rawValue),
            goal: plano.objetivo.rawValue,
            level: plano.nivel.rawValue,
            reason: motivo,
            dor: dor,
            pesoKg: pesoKg,
            historico: cargas.prefix(GeneratePlanRequestDTO.maximoDeCargas).map(CargaUsadaDTO.init)
        )
    }
}

/// Resposta 200 do `substitute-exercise`: as opções, na posição do original.
struct SubstituteExerciseResponseDTO: Decodable, Sendable {
    var options: [SwapOptionDTO]
    var meta: SubstituteExerciseMetaDTO
}

/// Um exercício com um campo a mais, no mesmo nível dos outros.
struct SwapOptionDTO: Decodable, Sendable {
    var exercise: ExerciseDTO
    var otherMuscle: String?

    private enum CodingKeys: String, CodingKey { case otherMuscle }

    init(exercise: ExerciseDTO, otherMuscle: String? = nil) {
        self.exercise = exercise
        self.otherMuscle = otherMuscle
    }

    init(from decoder: any Decoder) throws {
        exercise = try ExerciseDTO(from: decoder)
        otherMuscle = try decoder.container(keyedBy: CodingKeys.self).decodeIfPresent(String.self, forKey: .otherMuscle)
    }

    /// Gera o id do exercício: chamar uma vez só por opção.
    var toDomain: AlternativaTroca {
        AlternativaTroca(exercicio: exercise.toDomain, outroMusculo: otherMuscle.flatMap(Musculo.init(rawValue:)))
    }
}

struct SubstituteExerciseMetaDTO: Decodable, Sendable {
    var retries: Int
    var latencyMs: Int
}
