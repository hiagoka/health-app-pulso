import Foundation

/// Corpo do `POST adjust-plan`. Espelha `domain/adjustRequest.ts` da Edge
/// Function (`supabase/functions/adjust-plan`). A resposta tem o mesmo shape da
/// do `generate-plan`, então reaproveita `GeneratePlanResponseDTO`.
struct AdjustPlanRequestDTO: Encodable, Sendable {
    var plan: TrainingPlanDTO
    var summary: WeekSummaryDTO
    var feedback: String?
    /// A dor ou lesão do perfil.
    var dor: String?
    /// O peso do corpo e os já usados limitam a carga de uma troca.
    var pesoKg: Double?
    var historico: [CargaUsadaDTO]
}

struct WeekSummaryDTO: Encodable, Sendable {
    var sessionsCompleted: Int
    var sessionsPlanned: Int
    var days: [DaySummaryDTO]
}

struct DaySummaryDTO: Encodable, Sendable {
    var dayIndex: Int
    var completed: Bool
    var exercises: [ExerciseSummaryDTO]
}

struct ExerciseSummaryDTO: Encodable, Sendable {
    var name: String
    var plannedSets: Int
    var completedSets: Int
    var avgLoadKg: Double?
    var avgReps: Double?
    var avgRpe: Double?

    private enum CodingKeys: String, CodingKey {
        case name, plannedSets, completedSets, avgLoadKg, avgReps, avgRpe
    }

    /// As médias são `nullable()` mas não `optional()` no schema do servidor:
    /// a chave precisa ir no JSON como `null`, não ser omitida (o que o
    /// `encodeIfPresent` sintetizado faria).
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(plannedSets, forKey: .plannedSets)
        try container.encode(completedSets, forKey: .completedSets)
        try container.encode(avgLoadKg, forKey: .avgLoadKg)
        try container.encode(avgReps, forKey: .avgReps)
        try container.encode(avgRpe, forKey: .avgRpe)
    }
}

extension AdjustPlanRequestDTO {
    init(
        plano: Plano, resumo: ResumoSemana, feedback: String?, dor: String? = nil, pesoKg: Double? = nil,
        cargas: [CargaUsada] = []
    ) {
        self.init(
            plan: TrainingPlanDTO(plano: plano), summary: WeekSummaryDTO(resumo: resumo), feedback: feedback, dor: dor,
            pesoKg: pesoKg,
            historico: cargas.prefix(GeneratePlanRequestDTO.maximoDeCargas).map(CargaUsadaDTO.init)
        )
    }
}

extension WeekSummaryDTO {
    init(resumo: ResumoSemana) {
        self.init(
            sessionsCompleted: resumo.treinosConcluidos,
            sessionsPlanned: resumo.treinosPlanejados,
            days: resumo.dias.map(DaySummaryDTO.init)
        )
    }
}

private extension DaySummaryDTO {
    init(dia: ResumoDia) {
        self.init(dayIndex: dia.diaIndex, completed: dia.concluido, exercises: dia.exercicios.map(ExerciseSummaryDTO.init))
    }
}

private extension ExerciseSummaryDTO {
    init(exercicio: ResumoExercicio) {
        self.init(
            name: exercicio.nome,
            plannedSets: exercicio.seriesPlanejadas,
            completedSets: exercicio.seriesFeitas,
            avgLoadKg: exercicio.cargaMediaKg,
            avgReps: exercicio.repeticoesMedias,
            avgRpe: exercicio.rpeMedio
        )
    }
}
