import Foundation

/// Guarda no aparelho o treino escolhido para ser o próximo. Vale só para a
/// semana, então não vai para o plano nem para o servidor.
struct WorkoutChoiceStore {
    private static let chave = "treinoEscolhido"

    var defaults: UserDefaults = .standard

    func ler() -> EscolhaTreino? {
        defaults.data(forKey: Self.chave).flatMap { try? JSONDecoder().decode(EscolhaTreino.self, from: $0) }
    }

    func guardar(_ escolha: EscolhaTreino) {
        defaults.set(try? JSONEncoder().encode(escolha), forKey: Self.chave)
    }
}
