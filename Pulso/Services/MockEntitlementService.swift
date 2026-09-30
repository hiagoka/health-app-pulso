import Observation

/// Implementação em memória, para Previews e testes: status fixo, sem SDK.
@MainActor
@Observable
final class MockEntitlementService: EntitlementService {
    var isPremium: Bool

    init(isPremium: Bool = false) {
        self.isPremium = isPremium
    }

    func refresh() async {}

    static var free: MockEntitlementService { MockEntitlementService(isPremium: false) }
    static var premium: MockEntitlementService { MockEntitlementService(isPremium: true) }
}
