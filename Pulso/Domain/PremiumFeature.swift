/// Identifica um recurso bloqueado para usuários free, usado por
/// `.requiresPremium(feature:)` (ver `Features/Paywall/PremiumGate.swift`).
///
/// `ajustarPlano` tem o botão "Ajustar plano" em `PlanFlowView`,
/// `progressoDetalhado` os gráficos e recordes de `ProgressoView` e
/// `substituirExercicio` o botão "Trocar exercício" na execução do treino. Gerar novo
/// plano ainda não existe no app, e o modificador já fica pronto para o dia
/// em que existir.
enum PremiumFeature: String, CaseIterable {
    case ajustarPlano
    case gerarNovoPlano
    case progressoDetalhado
    case substituirExercicio
}
