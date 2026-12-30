import Foundation

/// Guarda no aparelho os dias da semana em que a pessoa treina.
struct TrainingDaysStore {
    private static let chave = "diasDeTreino"

    var defaults: UserDefaults = .standard

    func ler() -> Set<DiaSemana> {
        Set((defaults.array(forKey: Self.chave) as? [Int] ?? []).compactMap(DiaSemana.init(rawValue:)))
    }

    func guardar(_ dias: Set<DiaSemana>) {
        defaults.set(dias.map(\.rawValue).sorted(), forKey: Self.chave)
    }
}
