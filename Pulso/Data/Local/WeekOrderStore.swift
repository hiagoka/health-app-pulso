import Foundation

/// Guarda no aparelho a ordem que a pessoa deu aos treinos. Vale só para a
/// semana, então não vai para o plano nem para o servidor.
struct WeekOrderStore {
    private static let chave = "ordemDaSemana"

    var defaults: UserDefaults = .standard

    func ler() -> OrdemSemana? {
        defaults.data(forKey: Self.chave).flatMap { try? JSONDecoder().decode(OrdemSemana.self, from: $0) }
    }

    func guardar(_ ordem: OrdemSemana) {
        defaults.set(try? JSONEncoder().encode(ordem), forKey: Self.chave)
    }
}
