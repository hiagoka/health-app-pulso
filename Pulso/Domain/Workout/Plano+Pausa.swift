/// Exercícios em pausa por causa de uma dor: continuam guardados no plano, mas
/// fora dos treinos.
extension Exercicio {
    var pausado: Bool { emPausa == true }

    /// Como o exercício volta de uma pausa: 10% mais leve, em passos de 0,5 kg,
    /// ou com uma série a menos se não usa carga.
    var voltandoDaPausa: Exercicio {
        var copia = self
        copia.emPausa = nil
        if cargaAlvoKg > 0 {
            // A folga evita que o ponto flutuante tire meio quilo (40 * 1.8 = 71.999…).
            let passos = (cargaAlvoKg * 1.8 + 0.000_001).rounded(.down)
            copia.cargaAlvoKg = max(passos * 0.5, min(cargaAlvoKg, 0.5))
        } else if series > 2 {
            copia.series -= 1
        }
        return copia
    }
}

extension Plano {
    /// O que há para treinar: sem os pausados e sem os dias que ficaram vazios.
    var semPausados: Plano {
        var copia = self
        copia.treinos = treinos.compactMap { treino in
            var treino = treino
            treino.exercicios.removeAll(where: \.pausado)
            return treino.exercicios.isEmpty ? nil : treino
        }
        return copia
    }

    /// Na ordem dos treinos.
    var pausados: [Exercicio] {
        treinos.sorted { $0.diaIndex < $1.diaIndex }
            .flatMap { $0.exercicios.sorted { $0.ordem < $1.ordem } }
            .filter(\.pausado)
    }

    var voltandoPausados: Plano {
        var copia = self
        copia.treinos = treinos.map { treino in
            var treino = treino
            treino.exercicios = treino.exercicios.map { $0.pausado ? $0.voltandoDaPausa : $0 }
            return treino
        }
        return copia
    }
}
