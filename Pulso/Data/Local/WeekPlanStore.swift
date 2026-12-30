import Foundation

/// Guarda no aparelho o dia de cada treino. Vale só para a semana, então não vai
/// para o plano nem para o servidor.
struct WeekPlanStore {
    private static let chave = "semanaMontada"

    var defaults: UserDefaults = .standard

    func ler() -> SemanaMontada? {
        defaults.data(forKey: Self.chave).flatMap { try? JSONDecoder().decode(SemanaMontada.self, from: $0) }
    }

    func guardar(_ semana: SemanaMontada) {
        defaults.set(try? JSONEncoder().encode(semana), forKey: Self.chave)
    }
}
