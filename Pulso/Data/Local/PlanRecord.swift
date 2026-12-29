import Foundation
import SwiftData

/// Linha única com o plano ativo. `treinos` é um array de `Treino` (struct
/// Codable) guardado direto como atributo composto do SwiftData, sem tabela
/// relacional própria — não há necessidade de consultar exercícios
/// isoladamente ainda.
@Model
final class PlanRecord {
    var versao: Int
    var status: PlanoStatus
    var geradoEm: Date
    var objetivo: Objetivo
    var nivel: Nivel
    var diasPorSemana: Int
    var treinos: [Treino]
    var comecouEm: Date?

    init(from plano: Plano) {
        versao = plano.versao
        status = plano.status
        geradoEm = plano.geradoEm
        objetivo = plano.objetivo
        nivel = plano.nivel
        diasPorSemana = plano.diasPorSemana
        treinos = plano.treinos
        comecouEm = plano.comecouEm
    }

    func update(from plano: Plano) {
        versao = plano.versao
        status = plano.status
        geradoEm = plano.geradoEm
        objetivo = plano.objetivo
        nivel = plano.nivel
        diasPorSemana = plano.diasPorSemana
        treinos = plano.treinos
        comecouEm = plano.comecouEm
    }

    func toDomain() -> Plano {
        Plano(
            versao: versao, status: status, geradoEm: geradoEm, objetivo: objetivo,
            nivel: nivel, diasPorSemana: diasPorSemana, treinos: treinos, comecouEm: comecouEm
        )
    }
}
