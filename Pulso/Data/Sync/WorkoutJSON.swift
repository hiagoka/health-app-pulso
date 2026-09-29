import Foundation

/// Encoder/decoder únicos usados em toda a ponta de sincronização: o payload
/// guardado na outbox local, a chamada à Edge Function, e os testes. Datas em
/// ISO 8601 (sem frações de segundo), o mesmo formato que a Edge Function
/// `sync-workout-logs` espera.
enum WorkoutJSON {
    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
