import Testing
@testable import Pulso

@MainActor
struct EntitlementServiceTests {
    @Test func isPremiumFalseMapeiaParaFree() {
        let service = MockEntitlementService(isPremium: false)
        #expect(service.entitlement == .free)
    }

    @Test func isPremiumTrueMapeiaParaPremium() {
        let service = MockEntitlementService(isPremium: true)
        #expect(service.entitlement == .premium)
    }
}
