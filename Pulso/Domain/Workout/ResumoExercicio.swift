/// O que o usuário de fato fez num exercício do plano, resumido para o
/// ajuste semanal. Médias são `nil` quando nenhuma série foi registrada
/// (ou, no caso do RPE, quando nenhuma série tem RPE preenchido).
struct ResumoExercicio: Equatable {
    var nome: String
    var seriesPlanejadas: Int
    var seriesFeitas: Int
    var cargaMediaKg: Double?
    var repeticoesMedias: Double?
    var rpeMedio: Double?
}
