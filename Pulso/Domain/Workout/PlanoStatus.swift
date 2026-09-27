/// Os raw values batem com `TrainingPlanStatusSchema` da Edge Function
/// generate-plan (domain/plan.ts), que usa literais em inglês mesmo com o
/// resto do contrato em português.
enum PlanoStatus: String, Codable, Equatable {
    case ativo = "active"
    case rascunho = "draft"
    case arquivado = "archived"
}
