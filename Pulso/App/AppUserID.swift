import Foundation
import Security

/// Identificador estável do device, gerado uma vez e persistido no Keychain
/// (sobrevive a reinstalação do app, ao contrário do `UserDefaults` — sem
/// isso, reinstalar bastaria pra burlar o limite de uma geração grátis).
///
/// É o mesmo valor passado como `appUserID` pro RevenueCat
/// (`Purchases.configure`, em `AppContainer.live()`) e enviado no header
/// `x-pulso-user-id` em toda chamada a `generate-plan`, pro backend casar
/// com o `app_user_id` que o RevenueCat manda pro webhook
/// (`supabase/functions/revenuecat-webhook`). O app ainda não tem Supabase
/// Auth — este ID é o único jeito do backend saber "quem" está perguntando.
enum AppUserID {
    private static let service = "com.hiagokalil.pulso.appUserID"
    private static let account = "appUserID"

    static func current() -> String {
        if let existing = readFromKeychain() {
            return existing
        }
        let generated = UUID().uuidString
        writeToKeychain(generated)
        return generated
    }

    private static func readFromKeychain() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func writeToKeychain(_ value: String) {
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(baseQuery as CFDictionary)

        var attributes = baseQuery
        attributes[kSecValueData as String] = Data(value.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attributes as CFDictionary, nil)
    }
}
