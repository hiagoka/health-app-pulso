import Foundation

/// URL e chave anônima do Supabase, lidas do Info.plist (preenchido a partir
/// de `Config/*.xcconfig` — ver `Config/Local.example.xcconfig`, nunca
/// hardcoded).
enum SupabaseEnvironment {
    static var functionsURL: URL { url(path: "functions/v1") }
    static var authURL: URL { url(path: "auth/v1") }

    /// Onde a sessão fica no Keychain. Uma por servidor: a identidade criada
    /// num (o local, por exemplo) não vale no outro, e o app insistiria nela
    /// até o token vencer.
    static func sessionKey(for url: URL) -> String {
        "pulso.auth.\(url.host() ?? "local")"
    }

    static var anonKey: String { infoValue(for: "SUPABASE_ANON_KEY") }

    private static var baseURL: String { infoValue(for: "SUPABASE_URL") }

    private static func url(path: String) -> URL {
        guard let url = URL(string: "\(baseURL)/\(path)") else {
            fatalError("SUPABASE_URL inválida no Info.plist: \(baseURL)")
        }
        return url
    }

    private static func infoValue(for key: String) -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else {
            fatalError("\(key) não configurada — copie Config/Local.example.xcconfig para Config/Local.xcconfig.")
        }
        return value
    }
}
