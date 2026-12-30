import Foundation

/// Key pública do RevenueCat, lida do Info.plist (preenchida a partir de
/// `Config/*.xcconfig` — ver `Config/Local.example.xcconfig`, nunca
/// hardcoded).
enum RevenueCatEnvironment {
    static var apiKey: String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "REVENUECAT_API_KEY") as? String, !value.isEmpty else {
            fatalError("REVENUECAT_API_KEY não configurada — copie Config/Local.example.xcconfig para Config/Local.xcconfig.")
        }
        return value
    }

    /// Premium sem compra, para testar no aparelho. Nunca na versão da loja.
    static var premiumDeTeste: Bool {
        #if DEBUG
        Bundle.main.object(forInfoDictionaryKey: "PREMIUM_DE_TESTE") as? String == "YES"
        #else
        false
        #endif
    }
}
