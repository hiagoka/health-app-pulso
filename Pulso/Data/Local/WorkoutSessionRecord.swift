import Foundation
import SwiftData

/// Uma sessão de treino (execução de um `Treino`). Diferente de
/// `OnboardingRecord`/`PlanRecord`, aqui existem várias linhas: uma por
/// sessão, é o histórico. `registros` é um array de `RegistroSerie` (struct
/// Codable) guardado direto como atributo composto, mesma técnica de
/// `PlanRecord.treinos`.
@Model
final class WorkoutSessionRecord {
    @Attribute(.unique) var id: String
    var diaIndex: Int
    var iniciadaEm: Date
    var concluidaEm: Date?
    var registros: [RegistroSerie]
    var foco: String?
    var nomes: [String: String]?

    init(from sessao: SessaoTreino) {
        id = sessao.id
        diaIndex = sessao.diaIndex
        iniciadaEm = sessao.iniciadaEm
        concluidaEm = sessao.concluidaEm
        registros = sessao.registros
        foco = sessao.foco
        nomes = sessao.nomes
    }

    func update(from sessao: SessaoTreino) {
        diaIndex = sessao.diaIndex
        iniciadaEm = sessao.iniciadaEm
        concluidaEm = sessao.concluidaEm
        registros = sessao.registros
        foco = sessao.foco
        nomes = sessao.nomes
    }

    func toDomain() -> SessaoTreino {
        SessaoTreino(
            id: id, diaIndex: diaIndex, iniciadaEm: iniciadaEm,
            concluidaEm: concluidaEm, registros: registros, foco: foco, nomes: nomes
        )
    }
}
