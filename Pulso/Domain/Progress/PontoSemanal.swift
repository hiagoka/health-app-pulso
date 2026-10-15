import Foundation

/// Totais de uma semana de calendário, para os gráficos de volume e de
/// frequência. Semanas sem treino aparecem zeradas, para o gráfico não pular.
struct PontoSemanal: Equatable, Identifiable {
    var inicioSemana: Date
    var volumeKg: Double
    var treinos: Int

    var id: Date { inicioSemana }
}
