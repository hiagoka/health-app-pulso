/// Identifica um recurso bloqueado para usuários free, usado por
/// `.requiresPremium(feature:)` (ver `Features/Paywall/PremiumGate.swift`).
///
/// Só `ajustarPlano` tem tela hoje (o botão "Ajustar plano" em `PlanFlowView`).
/// Gerar novo plano e progresso detalhado ainda não existem no app, e o
/// modificador já fica pronto para o dia em que existirem.
enum PremiumFeature: String, CaseIterable {
    case ajustarPlano
    case gerarNovoPlano
    case progressoDetalhado
}
