import Foundation

enum OnboardingValidationError: LocalizedError, Equatable {
    case objetivoNaoSelecionado
    case nivelNaoSelecionado
    case diasNaoSelecionado
    case diasAbaixoDoMinimo
    case diasAcimaDoMaximo
    case equipamentoVazio
    case pesoForaDoLimite

    var errorDescription: String? {
        switch self {
        case .objetivoNaoSelecionado:
            String(localized: "Selecione um objetivo")
        case .nivelNaoSelecionado:
            String(localized: "Selecione seu nível")
        case .diasNaoSelecionado:
            String(localized: "Selecione um número de dias")
        case .diasAbaixoDoMinimo:
            String(localized: "Selecione ao menos 1 dia por semana")
        case .diasAcimaDoMaximo:
            String(localized: "No máximo 7 dias por semana")
        case .equipamentoVazio:
            String(localized: "Selecione ao menos um equipamento")
        case .pesoForaDoLimite:
            String(localized: "Informe um peso entre 30 e 250 kg")
        }
    }
}
