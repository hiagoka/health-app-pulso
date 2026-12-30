import Foundation
import Observation
import RevenueCat

/// Implementação real de `EntitlementService`, sobre o SDK do RevenueCat.
///
/// `isPremium` começa com o último valor conhecido, lido do `UserDefaults`
/// (cache local), para a UI decidir o que mostrar sem esperar rede — o app
/// nunca trava numa tela de loading só por falta de conexão. Assim que o
/// `customerInfoStream` responde, o valor real substitui o cache e é
/// persistido de novo.
///
/// `Purchases.configure(withAPIKey:)` precisa já ter sido chamado antes
/// (ver `AppContainer.live()`); sem isso, `Purchases.shared` não existe e
/// esta classe simplesmente não escuta o stream, ficando só no valor em
/// cache.
@MainActor
@Observable
final class RevenueCatEntitlementService: EntitlementService {
    /// Chave do `UserDefaults` onde o último status conhecido fica salvo.
    static let cacheKey = "entitlement.isPremium.cache"

    private(set) var isPremium: Bool

    private let entitlementIdentifier: String
    private let defaults: UserDefaults
    private let premiumDeTeste: Bool

    init(
        entitlementIdentifier: String = "premium", defaults: UserDefaults = .standard,
        premiumDeTeste: Bool = RevenueCatEnvironment.premiumDeTeste
    ) {
        self.entitlementIdentifier = entitlementIdentifier
        self.defaults = defaults
        self.premiumDeTeste = premiumDeTeste
        isPremium = premiumDeTeste || defaults.bool(forKey: Self.cacheKey)

        guard Purchases.isConfigured else { return }
        Task { [weak self] in
            for await customerInfo in Purchases.shared.customerInfoStream {
                guard let self else { return }
                apply(customerInfo)
            }
        }
    }

    /// Faz a RevenueCat usar o mesmo id do servidor, para o webhook de uma
    /// compra encontrar o usuário certo em `entitlements`.
    nonisolated static func link(userID: String) async {
        guard Purchases.isConfigured, Purchases.shared.appUserID != userID else { return }
        _ = try? await Purchases.shared.logIn(userID)
    }

    func refresh() async {
        guard Purchases.isConfigured, let customerInfo = try? await Purchases.shared.customerInfo() else { return }
        apply(customerInfo)
    }

    private func apply(_ customerInfo: CustomerInfo) {
        let active = customerInfo.entitlements[entitlementIdentifier]?.isActive == true
        isPremium = premiumDeTeste || active
        defaults.set(active, forKey: Self.cacheKey)
    }
}
