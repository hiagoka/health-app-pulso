import Foundation

extension Treino {
    /// Ex.: "5 exercícios, ~30 min".
    var resumoDisplay: String {
        let quantidade = exercicios.count == 1
            ? String(localized: "1 exercício")
            : String(localized: "\(exercicios.count) exercícios")
        return "\(quantidade), ~\(minutosEstimados) min"
    }
}

extension Exercicio {
    /// Ex.: "4 × 8-10".
    var alvoDisplay: String { "\(series) × \(repsAlvo)" }

    /// Carga zero é a convenção do backend para peso corporal.
    var cargaDisplay: String {
        cargaAlvoKg > 0 ? "\(cargaAlvoKg.formatted()) kg" : String(localized: "Peso do corpo")
    }
}

extension [String] {
    /// Ex.: "ombros e tríceps". Sempre em português, como o resto do texto,
    /// mesmo com o aparelho em outro idioma.
    var listaDisplay: String {
        formatted(.list(type: .and).locale(Locale(identifier: "pt_BR")))
    }
}

extension Musculo {
    var displayName: String {
        switch self {
        case .peito: String(localized: "peito")
        case .costas: String(localized: "costas")
        case .ombros: String(localized: "ombros")
        case .biceps: String(localized: "bíceps")
        case .triceps: String(localized: "tríceps")
        case .quadriceps: String(localized: "frente da coxa")
        case .posterior: String(localized: "parte de trás da coxa")
        case .gluteos: String(localized: "glúteos")
        case .panturrilha: String(localized: "panturrilha")
        case .abdomen: String(localized: "abdômen")
        case .corpoTodo: String(localized: "corpo todo")
        }
    }
}

extension MusculosRepetidos {
    /// Ex.: "Usa ombros e tríceps, que você treinou ontem". Só informa.
    var avisoDisplay: String {
        let lista = musculos.map(\.displayName).listaDisplay
        return hoje
            ? String(localized: "Usa \(lista), que você treinou hoje")
            : String(localized: "Usa \(lista), que você treinou ontem")
    }
}

extension ConflitoOrdem {
    var avisoDisplay: String {
        switch self {
        case .recente(let treino, let repete):
            "\(treino.foco): \(repete.avisoDisplay.primeiraMinuscula)."
        case .seguidos(let um, let outro, let musculos):
            String(localized: "\(um.foco) e \(outro.foco) ficam em dias seguidos, e os dois usam \(musculos.map(\.displayName).listaDisplay).")
        }
    }
}

private extension String {
    var primeiraMinuscula: String { prefix(1).lowercased() + dropFirst() }
}

extension DiaSemana {
    /// Ex.: "Seg".
    var curto: String {
        switch self {
        case .domingo: String(localized: "Dom")
        case .segunda: String(localized: "Seg")
        case .terca: String(localized: "Ter")
        case .quarta: String(localized: "Qua")
        case .quinta: String(localized: "Qui")
        case .sexta: String(localized: "Sex")
        case .sabado: String(localized: "Sáb")
        }
    }

    var nome: String {
        switch self {
        case .domingo: String(localized: "Domingo")
        case .segunda: String(localized: "Segunda")
        case .terca: String(localized: "Terça")
        case .quarta: String(localized: "Quarta")
        case .quinta: String(localized: "Quinta")
        case .sexta: String(localized: "Sexta")
        case .sabado: String(localized: "Sábado")
        }
    }
}

extension AgendaSemana {
    /// Ex.: "Hoje", "Amanhã" ou "Quinta".
    func nomeDisplay(_ data: Date) -> String {
        switch diasAte(data) {
        case 0: String(localized: "Hoje")
        case 1: String(localized: "Amanhã")
        default: diaSemana(data).nome
        }
    }
}

extension AgendaSemana.Mudanca {
    var avisoDisplay: String {
        var frases = conflitos.map(\.avisoDisplay)
        if !conflitos.isEmpty {
            frases.append(String(localized: "Em dias seguidos, o músculo descansa pouco e você pode render menos."))
        }
        if let semLugar {
            frases.append(String(localized: "Não sobra outro dia para \(semLugar.foco) nesta semana."))
        }
        return frases.joined(separator: "\n\n")
    }
}
