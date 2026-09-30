import Foundation
import Testing
@testable import Pulso

@MainActor
struct RevenueCatEntitlementServiceTests {
    private func freshDefaults(_ nome: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: nome)!
        defaults.removePersistentDomain(forName: nome)
        return defaults
    }

    @Test func usaOValorEmCacheImediatamenteSemEsperarOSdk() {
        let defaults = freshDefaults(#function)
        defaults.set(true, forKey: RevenueCatEntitlementService.cacheKey)

        let service = RevenueCatEntitlementService(defaults: defaults)

        #expect(service.isPremium)
    }

    @Test func semCacheComecaComoFree() {
        let defaults = freshDefaults(#function)

        let service = RevenueCatEntitlementService(defaults: defaults)

        #expect(service.isPremium == false)
    }
}
