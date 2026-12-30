import Foundation

/// Exercícios em pausa por causa de uma dor: continuam guardados no plano, mas
/// fora dos treinos.
extension Exercicio {
    var pausado: Bool { emPausa == true }

    /// Dias inteiros em pausa, ou `nil` se não se sabe quando ela começou.
    func diasParado(em agora: Date = .now) -> Int? {
        pausadoEm.map { max(0, Int(agora.timeIntervalSince($0) / 86_400)) }
    }

    /// Como o exercício volta de uma pausa: mais leve, num peso que existe
    /// na academia, ou com menos séries se não usa carga.
    func voltandoDaPausa(em agora: Date = .now) -> Exercicio {
        let folga = FolgaDaVolta(diasParado: diasParado(em: agora))
        var copia = self
        copia.emPausa = nil
        copia.pausadoEm = nil
        if cargaAlvoKg > 0 {
            copia.cargaAlvoKg = min(PesoAcademia.abaixo(de: cargaAlvoKg * folga.fracaoDaCarga), cargaAlvoKg)
        } else if series > 2 {
            copia.series = max(2, series - folga.seriesAMenos)
        }
        return copia
    }
}

/// Quanto aliviar na volta, pelo tempo parado. As faixas vêm de
/// `docs/referencias-do-ajuste.md`; os números são escolha de cautela.
private enum FolgaDaVolta {
    case curta, media, longa

    init(diasParado: Int?) {
        switch diasParado {
        case .some(...21): self = .curta
        case .some(...56): self = .media
        case .some: self = .longa
        // Sem saber, não dá para supor que foi pouco.
        case nil: self = .media
        }
    }

    var fracaoDaCarga: Double {
        switch self {
        case .curta: 0.9
        case .media: 0.8
        case .longa: 0.7
        }
    }

    var seriesAMenos: Int { self == .curta ? 1 : 2 }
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

    func voltandoPausados(em agora: Date = .now) -> Plano {
        var copia = self
        copia.treinos = treinos.map { treino in
            var treino = treino
            treino.exercicios = treino.exercicios.map { $0.pausado ? $0.voltandoDaPausa(em: agora) : $0 }
            return treino
        }
        return copia
    }

    /// Marca quando cada pausa começou: as que já existiam em `anterior` mantêm
    /// a data delas. Compara por id, então vem depois de `reaproveitandoIds`.
    func datandoPausas(desde anterior: Plano, agora: Date = .now) -> Plano {
        let jaPausados = Dictionary(
            anterior.treinos.flatMap(\.exercicios).filter(\.pausado).map { ($0.id, $0.pausadoEm) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
        var copia = self
        copia.treinos = treinos.map { treino in
            var treino = treino
            treino.exercicios = treino.exercicios.map { exercicio in
                guard exercicio.pausado else { return exercicio }
                var exercicio = exercicio
                exercicio.pausadoEm = jaPausados[exercicio.id] ?? agora
                return exercicio
            }
            return treino
        }
        return copia
    }
}
