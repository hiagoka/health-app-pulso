import Foundation

/// O que está digitado no cartão da série antes de registrar. Guarda texto,
/// e não números, para aceitar um campo vazio ou pela metade.
struct SetEntry: Equatable {
    static let passoCargaKg = 2.5

    var cargaText: String
    var repeticoesText = ""
    var rpe: Int?

    private let cargaAlvoKg: Double
    private let repsAlvo: String
    private let passoRepeticoes: Int

    /// Já vem pronto para registrar com um toque: repete a série anterior ou,
    /// na primeira, usa a carga e o começo do alvo ("8-10" vira 8).
    init(exercicio: Exercicio, anterior: RegistroSerie? = nil) {
        cargaAlvoKg = exercicio.cargaAlvoKg
        repsAlvo = exercicio.repsAlvo
        passoRepeticoes = exercicio.alvoEmSegundos ? 5 : 1
        cargaText = Self.texto(anterior?.cargaKg ?? exercicio.cargaAlvoKg)
        repeticoesText = "\(anterior?.repeticoes ?? Self.inicio(exercicio.repsAlvo))"
    }

    /// Aceita vírgula ou ponto: o teclado segue a região do aparelho.
    var cargaKg: Double? { Double(cargaText.replacingOccurrences(of: ",", with: ".")) }
    var repeticoes: Int? { Int(repeticoesText) }

    mutating func aumentarCarga() { ajustarCarga(Self.passoCargaKg) }
    mutating func diminuirCarga() { ajustarCarga(-Self.passoCargaKg) }
    mutating func aumentarRepeticoes() { ajustarRepeticoes(passoRepeticoes) }
    mutating func diminuirRepeticoes() { ajustarRepeticoes(-passoRepeticoes) }

    /// Tocar de novo no valor escolhido limpa: o RPE é opcional.
    mutating func alternarRPE(_ valor: Int) { rpe = rpe == valor ? nil : valor }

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
            repeticoesText = "\(Self.inicio(repsAlvo))"
            return
        }
        repeticoesText = "\(max(1, repeticoes + passo))"
    }

    private static func inicio(_ repsAlvo: String) -> Int {
        Int(repsAlvo.drop { !$0.isNumber }.prefix { $0.isNumber }) ?? 1
    }

    /// Sem separador de milhar, que seria lido de volta como decimal.
    private static func texto(_ kg: Double) -> String {
        kg.formatted(.number.grouping(.never))
    }
}
