import Foundation

extension Plano {
    /// Prepara um plano recém-criado para tomar o lugar de `anterior`. Um
    /// exercício que continua, em qualquer dia, mantém o vínculo com o histórico,
    /// a carga que a pessoa já usa e a pausa por dor.
    /// - Parameter cargas: o que ela levantou de verdade. Sem isso, a carga do
    ///   plano antigo era só um chute, e não passa por cima da nova.
    func herdando(de anterior: Plano, cargas: [CargaUsada], agora: Date = .now) -> Plano {
        var restantes = Dictionary(
            anterior.treinos.flatMap(\.exercicios).map { ($0.nome.chaveDeNome, $0) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
        let usadas = Dictionary(
            cargas.map { ($0.nome.chaveDeNome, $0.cargaKg) }, uniquingKeysWith: { primeira, _ in primeira }
        )
        var copia = self
        copia.comecouEm = agora
        copia.treinos = treinos.map { treino in
            var treino = treino
            treino.exercicios = treino.exercicios.map { exercicio in
                // Um id só pode aparecer uma vez no plano.
                guard let antigo = restantes.removeValue(forKey: exercicio.nome.chaveDeNome) else { return exercicio }
                return exercicio.herdando(de: antigo, usadaKg: usadas[exercicio.nome.chaveDeNome])
            }
            return treino
        }
        return copia
    }
}

private extension Exercicio {
    func herdando(de antigo: Exercicio, usadaKg: Double?) -> Exercicio {
        var copia = self
        copia.id = antigo.id
        copia.emPausa = antigo.emPausa
        copia.pausadoEm = antigo.pausadoEm
        guard cargaAlvoKg > 0, antigo.cargaAlvoKg > 0 else { return copia }
        guard let usadaKg else {
            copia.cargaAlvoKg = min(cargaAlvoKg, antigo.cargaAlvoKg)
            return copia
        }
        // Um passo acima do que ela usou, no máximo: o ajuste pode ter subido.
        let antigaKg = min(antigo.cargaAlvoKg, max(PesoAcademia.proximo(de: usadaKg), usadaKg * 1.1))
        // Com mais repetições que antes, a carga antiga pode ficar pesada demais.
        let maisRepeticoes = minimoDeRepeticoes > antigo.minimoDeRepeticoes
        // O plano antigo pode ter um peso quebrado, de antes de `PesoAcademia`.
        copia.cargaAlvoKg = PesoAcademia.abaixo(
            de: maisRepeticoes ? min(cargaAlvoKg, antigaKg) : antigaKg
        )
        return copia
    }

    /// O 8 de "8-10".
    var minimoDeRepeticoes: Int {
        Int(repsAlvo.drop { !$0.isNumber }.prefix { $0.isNumber }) ?? 0
    }
}

extension String {
    /// Ignora maiúsculas, acentos e espaços nas pontas.
    var chaveDeNome: String {
        trimmingCharacters(in: .whitespaces)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
    }
}
