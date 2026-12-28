import Foundation

/// O rosto e a palavra de cada nota de esforço (RPE), de 1 a 10.
struct EffortLevel: Equatable {
    let rosto: String
    let nome: String

    private static let rostos = ["😌", "🙂", "😊", "😄", "😅", "😮‍💨", "😤", "😣", "😫", "🥵"]

    init(rpe: Int) {
        let nota = min(10, max(1, rpe))
        rosto = Self.rostos[nota - 1]
        nome = switch nota {
        case 1...2: String(localized: "Muito leve")
        case 3...4: String(localized: "Leve")
        case 5...6: String(localized: "Moderado")
        case 7...8: String(localized: "Pesado")
        case 9: String(localized: "Quase no limite")
        default: String(localized: "Esforço máximo")
        }
    }
}
