import Foundation

/// Um peso para a próxima série, a partir de como foi a que acabou. As regras e
/// de onde elas vêm estão em `docs/referencias-do-ajuste.md`.
struct SugestaoCarga: Equatable {
    var cargaKg: Double
    var sobe: Bool

    /// Esforço que deixa umas 2 ou 3 repetições de sobra: nele, nada muda.
    private static let esforcoIdeal = 7...8
    private static let mudancaPorPonto = 0.04
    private static let mudancaMaxima = 0.1
    /// Até esta nota sobrou tanto que vale o próximo peso, mesmo passando do máximo.
    private static let muitoLeve = 4

    /// `nil` quando o peso está bom, ou quando não dá para saber.
    /// - Parameter podeSubir: falso para quem contou de uma dor.
    init?(exercicio: Exercicio, serie: RegistroSerie, podeSubir: Bool) {
        guard let rpe = serie.rpe, serie.cargaKg > 0, !exercicio.alvoEmSegundos,
              let minimo = exercicio.repeticoesMinimas
        else { return nil }
        let cumpriu = serie.repeticoes >= minimo

        if rpe < Self.esforcoIdeal.lowerBound {
            guard podeSubir, cumpriu else { return nil }
            let fracao = min(Double(Self.esforcoIdeal.lowerBound - rpe) * Self.mudancaPorPonto, Self.mudancaMaxima)
            let nova = max(
                PesoAcademia.abaixo(de: serie.cargaKg * (1 + fracao)), PesoAcademia.proximo(de: serie.cargaKg)
            )
            // Nos pesos leves o próximo já pode ser um pulo grande.
            guard rpe <= Self.muitoLeve || nova <= serie.cargaKg * (1 + Self.mudancaMaxima) + 0.001 else { return nil }
            self.init(cargaKg: nova, sobe: true)
        } else if rpe > Self.esforcoIdeal.upperBound {
            // No limite e sem chegar ao alvo, pesou mais do que a nota diz.
            let fracao = cumpriu
                ? Double(rpe - Self.esforcoIdeal.upperBound) * Self.mudancaPorPonto
                : Self.mudancaMaxima
            let nova = min(
                PesoAcademia.perto(de: serie.cargaKg * (1 - fracao)), PesoAcademia.anterior(de: serie.cargaKg)
            )
            guard nova < serie.cargaKg else { return nil }
            self.init(cargaKg: nova, sobe: false)
        } else {
            return nil
        }
    }

    private init(cargaKg: Double, sobe: Bool) {
        self.cargaKg = cargaKg
        self.sobe = sobe
    }
}

extension Exercicio {
    /// O começo do alvo: "8-10" vira 8. `nil` para "até a falha".
    var repeticoesMinimas: Int? {
        Int(repsAlvo.drop { !$0.isNumber }.prefix { $0.isNumber })
    }
}

extension Plano {
    /// O plano com outra carga no exercício, ou `nil` se ele não está no plano.
    func comCarga(_ cargaKg: Double, exercicioId: String) -> Plano? {
        var copia = self
        for t in copia.treinos.indices {
            guard let e = copia.treinos[t].exercicios.firstIndex(where: { $0.id == exercicioId }) else { continue }
            copia.treinos[t].exercicios[e].cargaAlvoKg = cargaKg
            return copia
        }
        return nil
    }
}
