import Foundation

/// A carga de um exercício ao longo dos treinos, resumida para a tela.
struct EvolucaoCarga: Equatable {
    let pontos: [PontoEvolucao]
    let inicial: PontoEvolucao
    let maior: Double

    /// `nil` sem nenhum treino com carga.
    init?(pontos: [PontoEvolucao]) {
        guard let inicial = pontos.first, let maior = pontos.map(\.cargaMaximaKg).max() else { return nil }
        self.pontos = pontos
        self.inicial = inicial
        self.maior = maior
    }

    /// Quanto a maior carga passou da primeira. Nunca é negativo.
    var ganhoKg: Double { maior - inicial.cargaMaximaKg }
    /// Com um treino só não há linha para desenhar.
    var temLinha: Bool { pontos.count > 1 }
}
