/// Identifica um recurso bloqueado para usuários free, usado por
/// `.requiresPremium(feature:)` (ver `Features/Paywall/PremiumGate.swift`).
///
/// Nenhum destes recursos tem tela própria ainda (ajustar plano, gerar novo
/// plano e progresso detalhado não existem no app hoje). O modificador já
/// fica pronto para o dia em que existirem.
enum PremiumFeature: String, CaseIterable {
    case ajustarPlano
    case gerarNovoPlano
    case progressoDetalhado
}
