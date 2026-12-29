import Foundation

extension Objetivo {
    var displayName: String {
        switch self {
        case .perdaPeso: String(localized: "Perda de peso")
        case .ganhoMassa: String(localized: "Ganho de massa")
        case .condicionamento: String(localized: "Condicionamento")
        case .forca: String(localized: "Força")
        case .saudeGeral: String(localized: "Saúde geral")
        }
    }

    var subtitle: String {
        switch self {
        case .perdaPeso: String(localized: "Queimar gordura mantendo músculo")
        case .ganhoMassa: String(localized: "Hipertrofia e mais volume muscular")
        case .condicionamento: String(localized: "Fôlego, resistência e disposição")
        case .forca: String(localized: "Levantar mais peso nos básicos")
        case .saudeGeral: String(localized: "Mover o corpo com regularidade")
        }
    }

    /// SF Symbol como substituto pragmático dos ícones desenhados à mão no
    /// protótipo (o Claude Design gerou paths SVG próprios por objetivo).
    var systemImage: String {
        switch self {
        case .perdaPeso: "flame.fill"
        case .ganhoMassa: "dumbbell.fill"
        case .condicionamento: "wind"
        case .forca: "bolt.fill"
        case .saudeGeral: "heart.fill"
        }
    }
}

extension Nivel {
    var displayName: String {
        switch self {
        case .iniciante: String(localized: "Iniciante")
        case .intermediario: String(localized: "Intermediário")
        case .avancado: String(localized: "Avançado")
        }
    }

    /// Exemplo concreto de frequência para ajudar a diferenciar os três
    /// níveis, já que os nomes sozinhos são subjetivos.
    var subtitle: String {
        switch self {
        case .iniciante: String(localized: "Treina 0 ou 1 vez por semana")
        case .intermediario: String(localized: "Treina de 2 a 4 vezes por semana")
        case .avancado: String(localized: "Treina 5 vezes ou mais por semana")
        }
    }
}

extension Equipamento {
    var displayName: String {
        switch self {
        case .nenhum: String(localized: "Nenhum (peso do corpo)")
        case .halteres: String(localized: "Halteres")
        case .barraAnilhas: String(localized: "Barra e anilhas")
        case .maquinasAcademia: String(localized: "Máquinas de academia")
        case .elasticos: String(localized: "Elásticos")
        case .kettlebell: String(localized: "Kettlebell")
        }
    }

    /// Mesmo tratamento pragmático do `Objetivo.systemImage`: um SF Symbol
    /// por opção, só pra dar uma pista visual rápida do que cada equipamento é.
    var systemImage: String {
        switch self {
        case .nenhum: "figure.core.training"
        case .halteres: "dumbbell.fill"
        case .barraAnilhas: "figure.strengthtraining.traditional"
        case .maquinasAcademia: "building.2.fill"
        case .elasticos: "waveform.path"
        case .kettlebell: "scalemass.fill"
        }
    }
}

extension OnboardingStep {
    /// Rótulo curto em caixa alta, mostrado ao lado de "PASSO X DE 6".
    var kicker: String {
        switch self {
        case .objetivo: String(localized: "OBJETIVO")
        case .nivel: String(localized: "NÍVEL")
        case .diasDisponiveis: String(localized: "DIAS")
        case .equipamento: String(localized: "EQUIPAMENTO")
        case .peso: String(localized: "PESO")
        case .dor: String(localized: "DOR")
        }
    }
}

extension OnboardingDraft {
    /// Texto da resposta de dias, com singular e plural.
    static func diasDisplayName(_ dias: Int) -> String {
        dias == 1 ? String(localized: "1 dia") : String(localized: "\(dias) dias")
    }

    static func pesoDisplayName(_ pesoKg: Double?) -> String {
        pesoKg.map { "\($0.formatted()) kg" } ?? String(localized: "Não informado")
    }

    static func dorDisplayName(_ dor: String?) -> String {
        dor ?? String(localized: "Nenhuma")
    }
}
