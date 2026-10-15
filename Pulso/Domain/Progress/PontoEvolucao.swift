import Foundation

/// A maior carga de um exercício numa sessão, um ponto do gráfico de evolução.
struct PontoEvolucao: Equatable, Identifiable {
    var data: Date
    var cargaMaximaKg: Double

    var id: Date { data }
}
