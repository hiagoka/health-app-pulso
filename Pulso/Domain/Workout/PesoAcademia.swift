import Foundation

/// Só os pesos que existem na academia: de 1 em 1 kg nos leves, como nos
/// halteres, e de 2,5 em 2,5 kg a partir de 20. O servidor tem as mesmas contas
/// em `generate-plan/domain/gymLoad.ts`: mudar uma pede mudar a outra.
enum PesoAcademia {
    private static let pesoCheio = 20.0
    private static let menor = 1.0

    /// O maior que não passa de `kg`, e nunca menos que o menor peso.
    static func abaixo(de kg: Double) -> Double {
        let passo = kg < pesoCheio ? 1 : 2.5
        // A folga evita que o ponto flutuante perca um passo (0.7 * 50 = 34.99…).
        return max(menor, (kg / passo + 0.000_001).rounded(.down) * passo)
    }

    static func proximo(de kg: Double) -> Double {
        let base = abaixo(de: kg)
        if base > kg { return base }
        return base + (base < pesoCheio ? 1 : 2.5)
    }

    static func anterior(de kg: Double) -> Double {
        let base = abaixo(de: kg)
        if base < kg - 0.000_001 { return base }
        return max(menor, base - (base <= pesoCheio ? 1 : 2.5))
    }

    /// O mais perto; no meio do caminho, o mais leve.
    static func perto(de kg: Double) -> Double {
        let base = abaixo(de: kg)
        let seguinte = proximo(de: kg)
        return seguinte - kg < kg - base ? seguinte : base
    }
}
