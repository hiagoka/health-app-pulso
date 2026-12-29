import Foundation

/// Frases da tela de Progresso.
enum ProgressVoice {
    /// Compara os treinos desta semana com os da anterior. A semana ainda está
    /// correndo, então ficar atrás é o que falta, não uma queda.
    static func semana(treinos: Int, anterior: Int) -> String {
        if treinos == 0 { return String(localized: "Bora abrir a semana?") }
        if anterior == 0 { return String(localized: "A semana já começou bem.") }
        let diferenca = treinos - anterior
        if diferenca > 0 { return String(localized: "\(diferenca) a mais que na semana passada.") }
        if diferenca == 0 { return String(localized: "Empatou com a semana passada.") }
        return diferenca == -1
            ? String(localized: "Falta 1 para empatar com a semana passada.")
            : String(localized: "Faltam \(-diferenca) para empatar com a semana passada.")
    }
}

extension Double {
    /// Ex.: "1.890 kg" ou, a partir de dez toneladas, "21,3 t".
    var volumeDisplay: String {
        self >= 10_000
            ? "\((self / 1_000).formatted(.number.precision(.fractionLength(0...1)))) t"
            : "\(formatted(.number.precision(.fractionLength(0)))) kg"
    }

    /// Ex.: "58,8 kg".
    var cargaDisplay: String {
        "\(formatted(.number.precision(.fractionLength(0...1)))) kg"
    }
}
