@MainActor
protocol PlanRepository {
    /// Plano em cache local, ou `nil` se nenhum foi gerado ainda.
    func load() async throws -> Plano?
    /// Chama a Edge Function, salva o plano no cache local e o devolve. O plano
    /// reserva não é salvo: quem decide usá-lo é o usuário, ver `usarReserva`.
    func generate(from onboarding: OnboardingData) async throws -> GeracaoPlanoResultado
    /// Salva no cache local o plano reserva que o usuário aceitou usar.
    func usarReserva(_ plano: Plano) async throws
    /// Pede um plano para tomar o lugar de `atual` (premium). É só uma proposta,
    /// ainda não salva: quem decide é o usuário, ver `aplicarAjuste`. Lança se o
    /// servidor não fizer um plano para estas respostas.
    func proporNovo(para onboarding: OnboardingData, noLugarDe atual: Plano) async throws -> Plano
    /// Pede à Edge Function `adjust-plan` (premium) uma versão ajustada de
    /// `plano`, a partir do resumo da semana e de um feedback opcional. É só uma
    /// proposta: quem decide usá-la é o usuário, ver `aplicarAjuste`.
    func adjust(_ plano: Plano, resumo: ResumoSemana, feedback: String?) async throws -> AjustePlanoResultado
    /// Salva no cache local o plano ajustado que o usuário aceitou.
    func aplicarAjuste(_ plano: Plano) async throws
    /// Pede à Edge Function `substitute-exercise` (premium) opções para o lugar
    /// do exercício `exercicioId` do plano em cache. Não grava nada: quem
    /// escolhe é o usuário, ver `substituir`. O equipamento vem do onboarding,
    /// pra IA não sugerir algo que o usuário não tem.
    func alternativas(
        exercicioId: String, equipamento: [Equipamento], motivo: String?, jaVistas: [String]
    ) async throws -> [AlternativaTroca]
    /// Grava no plano em cache `novo` no lugar do exercício `exercicioId`.
    func substituir(exercicioId: String, por novo: Exercicio) async throws -> TrocaExercicioResultado
}
