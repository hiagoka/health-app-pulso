import Foundation

/// `generatedAt` chega como `2026-09-27T10:00:00.000Z` (com milissegundos) no
/// caminho normal, mas o `ISO8601DateFormatter` padrão só aceita datas sem
/// fração de segundo — por isso tenta as duas formas.
// ISO8601DateFormatter é seguro para leitura concorrente depois de configurado;
// nonisolated(unsafe) documenta essa garantia pro compilador de Swift 6.
enum ISO8601DateParser {
    nonisolated(unsafe) private static let comFracionarios: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    nonisolated(unsafe) private static let semFracionarios = ISO8601DateFormatter()

    static func parse(_ value: String) -> Date? {
        comFracionarios.date(from: value) ?? semFracionarios.date(from: value)
    }

    /// O caminho inverso, para enviar datas ao backend (`z.iso.datetime()`
    /// exige o `Z` final).
    static func string(from date: Date) -> String {
        comFracionarios.string(from: date)
    }
}
