import Foundation

/// Mapeamento DTO <-> Domain. Fica aqui, não em `Domain`, porque conhece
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

extension ExerciseDTO {
    var toDomain: Exercicio {
        Exercicio(
            id: id ?? UUID().uuidString,
            ordem: order,
            nome: name,
            series: sets,
            repsAlvo: reps,
            cargaAlvoKg: loadKg,
            descansoSegundos: restSeconds.map(Int.init),
            observacoes: notes,
            emPausa: paused == true ? true : nil
        )
    }
}

/// O caminho inverso, usado para mandar o plano atual ao `adjust-plan`. O `id`
/// do exercício não vai: é só do app, e o servidor nunca o devolve.
extension TrainingPlanDTO {
    init(plano: Plano) {
        self.init(
            version: plano.versao,
            status: plano.status.rawValue,
            generatedAt: ISO8601DateParser.string(from: plano.geradoEm),
            goal: plano.objetivo.rawValue,
            level: plano.nivel.rawValue,
            daysPerWeek: plano.diasPorSemana,
            days: plano.treinos.map(PlanDayDTO.init)
        )
    }
}

private extension PlanDayDTO {
    init(treino: Treino) {
        self.init(dayIndex: treino.diaIndex, focus: treino.foco, exercises: treino.exercicios.map(ExerciseDTO.init))
    }
}

private extension ExerciseDTO {
    init(exercicio: Exercicio) {
        self.init(
            id: nil,
            order: exercicio.ordem,
            name: exercicio.nome,
            sets: exercicio.series,
            reps: exercicio.repsAlvo,
            loadKg: exercicio.cargaAlvoKg,
            restSeconds: exercicio.descansoSegundos.map(Double.init),
            notes: exercicio.observacoes,
            paused: exercicio.emPausa
        )
    }
}
