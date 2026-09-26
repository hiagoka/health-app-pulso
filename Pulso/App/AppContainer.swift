import Observation

/// Raiz de injeção de dependências. Repositories e Services são criados aqui
/// e entregues às Features via `Environment` ou `init`. Único lugar do app
/// onde a criação de dependências concretas é permitida.
@MainActor
@Observable
final class AppContainer {
    init() {}
}
