import Foundation

/// Mapeamento DTO -> Domain. Fica aqui, não em `Domain`, porque conhece
/// detalhes de transporte (strings de enum e data em vez dos tipos de
/// verdade) que o Domain não deveria enxergar.
extension TrainingPlanDTO {
    func toDomain() throws -> Plano {
        guard let status = PlanoStatus(rawValue: status) else { throw PlanoErro.respostaInvalida }
        guard let objetivo = Objetivo(rawValue: goal) else { throw PlanoErro.respostaInvalida }
        guard let nivel = Nivel(rawValue: level) else { throw PlanoErro.respostaInvalida }
        guard let geradoEm = ISO8601DateParser.parse(generatedAt) else { throw PlanoErro.respostaInvalida }
        return Plano(
            versao: version,
            status: status,
            geradoEm: geradoEm,
            objetivo: objetivo,
            nivel: nivel,
            diasPorSemana: daysPerWeek,
            treinos: days.map(\.toDomain)
        )
    }
}

private extension PlanDayDTO {
    var toDomain: Treino {
        Treino(diaIndex: dayIndex, foco: focus, exercicios: exercises.map(\.toDomain))
    }
}

private extension ExerciseDTO {
    var toDomain: Exercicio {
        Exercicio(
            id: id ?? UUID().uuidString,
            ordem: order,
            nome: name,
            series: sets,
            repsAlvo: reps,
            cargaAlvoKg: loadKg,
            descansoSegundos: restSeconds.map(Int.init),
            observacoes: notes
        )
    }
}
