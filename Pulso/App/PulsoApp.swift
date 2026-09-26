import SwiftUI

@main
struct PulsoApp: App {
    @State private var container: AppContainer

    init() {
        do {
            _container = State(initialValue: try AppContainer.live())
        } catch {
            // Sem armazenamento local o app não consegue guardar nenhum dado.
            fatalError("Não foi possível abrir o armazenamento local: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(container)
        }
    }
}
