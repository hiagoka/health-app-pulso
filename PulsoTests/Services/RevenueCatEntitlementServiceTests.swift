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

        let service = RevenueCatEntitlementService(defaults: defaults, premiumDeTeste: false)

        #expect(service.isPremium == false)
    }

    /// Não vira cache: sem a opção, o app volta ao valor de verdade.
    @Test func premiumDeTesteNaoFicaGuardado() {
        let defaults = freshDefaults(#function)

        #expect(RevenueCatEntitlementService(defaults: defaults, premiumDeTeste: true).isPremium)
        #expect(!RevenueCatEntitlementService(defaults: defaults, premiumDeTeste: false).isPremium)
    }
}
