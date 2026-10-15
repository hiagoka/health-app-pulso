@MainActor
protocol PlanRepository {
    /// Plano em cache local, ou `nil` se nenhum foi gerado ainda.
    func load() async throws -> Plano?
    /// Chama a Edge Function, salva o resultado no cache local e o devolve.
    func generate(from onboarding: OnboardingData) async throws -> Plano
    /// Pede à Edge Function `adjust-plan` (premium) uma versão ajustada de
    /// `plano`, a partir do resumo da semana e de um feedback opcional. Se o
    /// ajuste for aplicado, substitui o plano no cache local.
    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado
}
