import Foundation

struct Plano: Codable, Equatable {
    var versao: Int
    var status: PlanoStatus
    var geradoEm: Date
    var objetivo: Objetivo
    var nivel: Nivel
    var diasPorSemana: Int
    var treinos: [Treino]
}

extension Plano {
    /// Se o plano foi feito para estas respostas. O equipamento fica de fora
    /// porque o plano não o guarda.
    func segue(_ onboarding: OnboardingData) -> Bool {
        objetivo == onboarding.objetivo
            && nivel == onboarding.nivel
            && treinos.count == onboarding.diasDisponiveis
    }
}
