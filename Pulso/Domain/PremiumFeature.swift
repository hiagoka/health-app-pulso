/// Identifica um recurso bloqueado para usuários free, usado por
/// `.requiresPremium(feature:)` (ver `Features/Paywall/PremiumGate.swift`).
///
/// `ajustarPlano` tem o botão "Ajustar plano" em `PlanFlowView` e
/// `progressoDetalhado` os gráficos e recordes de `ProgressoView`. Gerar novo
/// plano ainda não existe no app, e o modificador já fica pronto para o dia
/// em que existir.
enum PremiumFeature: String, CaseIterable {
    case ajustarPlano
    case gerarNovoPlano
    case progressoDetalhado
}
