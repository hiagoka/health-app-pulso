/// O desenho do eletro de um treino: poucas batidas, com alturas, espaços e
/// ondas próprios. O mesmo treino gera sempre o mesmo desenho.
struct HeartbeatPattern: Equatable {
    struct Batida: Equatable {
        /// Posição ao longo da linha, de 0 a 1.
        var centro: Double
        /// Alturas em relação ao desenho: a onda antes do pico, o pico, a
        /// descida e a onda de recuperação.
        var antes: Double
        var pico: Double
        var descida: Double
        var depois: Double
        /// Largura da onda de recuperação, em relação à batida.
        var larguraDepois: Double
    }

    let batidas: [Batida]

    /// - Parameters:
    ///   - intensidades: de 0 a 1, uma por exercício; dão a altura dos picos.
    ///   - semente: o que identifica o treino; dá o resto do desenho.
    init(intensidades: [Double], semente: String) {
        var sorteio = Sorteio(semente: semente)
        // Duas ou três batidas, para o desenho respirar.
        let centros = intensidades.count <= 3 ? [0.36, 0.72] : [0.2, 0.49, 0.78]
        let folga = intensidades.count <= 3 ? 0.08 : 0.035

        batidas = centros.enumerated().map { indice, centro in
            let peso = Self.media(intensidades, parte: indice, de: centros.count)
            return Batida(
                centro: centro + sorteio.entre(-folga, folga),
                antes: sorteio.entre(0.05, 0.2),
                pico: min(1, max(0.45, 0.58 + 0.35 * peso + sorteio.entre(-0.22, 0.22))),
                descida: sorteio.entre(0.06, 0.25),
                depois: sorteio.entre(0.12, 0.42),
                larguraDepois: sorteio.entre(0.05, 0.085)
            )
        }
    }

    /// Média dos exercícios que cabem a uma batida, na ordem do treino.
    private static func media(_ valores: [Double], parte: Int, de partes: Int) -> Double {
        guard !valores.isEmpty else { return 1 }
        let inicio = parte * valores.count / partes
        let fim = max(inicio + 1, (parte + 1) * valores.count / partes)
        let grupo = valores[inicio..<min(fim, valores.count)]
        return grupo.reduce(0, +) / Double(grupo.count)
    }
}

/// Números que parecem aleatórios, mas se repetem para a mesma semente. O
/// `Hasher` do Swift muda a cada abertura do app, então não serve.
private struct Sorteio {
    private var estado: UInt64

    init(semente: String) {
        // FNV-1a.
        estado = semente.utf8.reduce(0xcbf2_9ce4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
    }

    /// SplitMix64.
    mutating func entre(_ minimo: Double, _ maximo: Double) -> Double {
        estado &+= 0x9e37_79b9_7f4a_7c15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
        z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
        z ^= z >> 31
        return minimo + (maximo - minimo) * Double(z >> 11) / Double(1 << 53)
    }
}
