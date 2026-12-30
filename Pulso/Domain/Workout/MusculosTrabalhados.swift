import Foundation

/// Os músculos que cada movimento cansa, pelo nome do exercício. Serve só para
/// avisar que um treino repete o que acabou de ser treinado. Abdômen fica de
/// fora: repetir em dias seguidos não pede cuidado. A tabela ainda espera a
/// revisão de um profissional.
extension Musculo {
    static func trabalhados(em nome: String) -> Set<Musculo> {
        let nome = nome.chaveDeNome
        return porMovimento.first { nome.range(of: $0.padrao, options: .regularExpression) != nil }?.musculos ?? []
    }

    // A ordem importa: vale o primeiro que combinar ("panturrilha no leg press"
    // não é leg press, "flexão de joelho" não é flexão de braço).
    private static let porMovimento: [(padrao: String, musculos: Set<Musculo>)] = [
        ("panturrilha|gemeos", [.panturrilha]),
        ("leg ?press|agachamento|hack|squat|afundo|avanco|passada|bulgaro|step|goblet", [.quadriceps, .gluteos]),
        ("stiff|romeno|\\bterra\\b|deadlift|swing", [.posterior, .gluteos]),
        ("elevacao pelvica|hip thrust|glute|coice|abdutora|abducao", [.gluteos]),
        ("flexora|(flexao|flexor) de (joelho|perna)", [.posterior]),
        ("extensora|extensao de (joelho|perna)", [.quadriceps]),
        ("(crucifixo|voador|peck ?deck|fly) (inverso|invertido)|face ?pull", [.ombros]),
        ("crucifixo|voador|peck ?deck|cross ?over|\\bfly\\b", [.peito]),
        ("supino|chest press|flexao|mergulho|paralelas", [.peito, .ombros, .triceps]),
        ("pull.?over|pull.?down", [.costas]),
        ("puxada|barra fixa", [.costas, .biceps]),
        ("remada alta", [.ombros]),
        ("remada", [.costas, .biceps]),
        ("desenvolvimento|militar|shoulder press|arnold", [.ombros, .triceps]),
        ("elevacao (lateral|frontal)", [.ombros]),
        ("encolhimento", [.costas]),
        ("triceps|frances", [.triceps]),
        ("rosca|biceps", [.biceps]),
    ]
}

extension Treino {
    var musculos: Set<Musculo> {
        exercicios.reduce(into: []) { $0.formUnion(Musculo.trabalhados(em: $1.nome)) }
    }
}

/// Músculos de um treino que já foram treinados hoje ou ontem.
struct MusculosRepetidos: Equatable {
    var musculos: [Musculo]
    var hoje: Bool
}

extension MusculosRepetidos {
    /// O que cada dia do plano repete do que foi treinado há pouco. Conta só o
    /// que teve série registrada; dias que não repetem nada ficam de fora.
    static func porDia(
        plano: Plano, sessoes: [SessaoTreino], agora: Date = .now, calendar: Calendar = .current
    ) -> [Int: MusculosRepetidos] {
        let nomes = Dictionary(
            plano.treinos.flatMap(\.exercicios).map { ($0.id, $0.nome) }, uniquingKeysWith: { primeiro, _ in primeiro }
        )
        var deHoje: Set<Musculo> = [], deOntem: Set<Musculo> = []
        let ontem = calendar.date(byAdding: .day, value: -1, to: agora)
        for sessao in sessoes {
            for registro in sessao.registros {
                guard let nome = sessao.nomes?[registro.exercicioId] ?? nomes[registro.exercicioId] else { continue }
                if calendar.isDate(registro.completedAt, inSameDayAs: agora) {
                    deHoje.formUnion(Musculo.trabalhados(em: nome))
                } else if let ontem, calendar.isDate(registro.completedAt, inSameDayAs: ontem) {
                    deOntem.formUnion(Musculo.trabalhados(em: nome))
                }
            }
        }

        var repetidos: [Int: MusculosRepetidos] = [:]
        for treino in plano.semPausados.treinos {
            let doTreino = treino.musculos
            for (recentes, hoje) in [(deHoje, true), (deOntem, false)] where repetidos[treino.diaIndex] == nil {
                let iguais = Musculo.allCases.filter { doTreino.contains($0) && recentes.contains($0) }
                if !iguais.isEmpty { repetidos[treino.diaIndex] = MusculosRepetidos(musculos: iguais, hoje: hoje) }
            }
        }
        return repetidos
    }
}
