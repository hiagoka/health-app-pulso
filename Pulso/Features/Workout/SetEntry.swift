import Foundation

/// O que está digitado no cartão da série antes de registrar. Guarda texto,
/// e não números, para aceitar um campo vazio ou pela metade.
struct SetEntry: Equatable {
    static let passoCargaKg = 2.5

    var cargaText: String
    var repeticoesText = ""

    private let cargaAlvoKg: Double
    private let repeticoesAlvo: Int
    private let passoRepeticoes: Int

    /// Já vem pronto para registrar com um toque: repete a série anterior ou,
    /// na primeira, usa a carga e o começo do alvo ("8-10" vira 8). A carga
    /// que a pessoa aceitou no descanso passa na frente.
    init(exercicio: Exercicio, anterior: RegistroSerie? = nil, cargaAceita: Double? = nil) {
        cargaAlvoKg = exercicio.cargaAlvoKg
        repeticoesAlvo = exercicio.repeticoesMinimas ?? 1
        passoRepeticoes = exercicio.alvoEmSegundos ? 5 : 1
        cargaText = Self.texto(cargaAceita ?? anterior?.cargaKg ?? exercicio.cargaAlvoKg)
        repeticoesText = "\(anterior?.repeticoes ?? exercicio.repeticoesMinimas ?? 1)"
    }

    /// Aceita vírgula ou ponto: o teclado segue a região do aparelho.
    var cargaKg: Double? { Double(cargaText.replacingOccurrences(of: ",", with: ".")) }
    var repeticoes: Int? { Int(repeticoesText) }

    mutating func aumentarCarga() { ajustarCarga(Self.passoCargaKg) }
    mutating func diminuirCarga() { ajustarCarga(-Self.passoCargaKg) }
    mutating func aumentarRepeticoes() { ajustarRepeticoes(passoRepeticoes) }
    mutating func diminuirRepeticoes() { ajustarRepeticoes(-passoRepeticoes) }

    private mutating func ajustarCarga(_ passo: Double) {
        guard let cargaKg else {
            cargaText = Self.texto(cargaAlvoKg)
            return
        }
        cargaText = Self.texto(max(0, cargaKg + passo))
    }

    /// Com o campo vazio, o primeiro toque traz o começo do alvo ("8-10" vira 8).
    private mutating func ajustarRepeticoes(_ passo: Int) {
        guard let repeticoes else {
            repeticoesText = "\(repeticoesAlvo)"
            return
        }
        repeticoesText = "\(max(1, repeticoes + passo))"
    }

    /// Sem separador de milhar, que seria lido de volta como decimal.
    private static func texto(_ kg: Double) -> String {
        kg.formatted(.number.grouping(.never))
    }
}
