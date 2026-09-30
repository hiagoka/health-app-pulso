import SwiftUI

/// Bloqueia um recurso premium: usuário free não consegue interagir com o
/// conteúdo, e o toque abre o paywall numa sheet. Usuário premium não
/// percebe diferença nenhuma.
private struct RequiresPremiumModifier: ViewModifier {
    let feature: PremiumFeature
    let entitlement: any EntitlementService

    @State private var showPaywall = false

    func body(content: Content) -> some View {
        content
            .allowsHitTesting(entitlement.isPremium)
            .overlay {
                if !entitlement.isPremium {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { showPaywall = true }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallSheetView { showPaywall = false }
            }
    }
}

extension View {
    /// - Parameter feature: só para contexto/analytics futuro, não muda o
    ///   conteúdo do paywall (esse vem do painel do RevenueCat).
    func requiresPremium(feature: PremiumFeature, entitlement: any EntitlementService) -> some View {
        modifier(RequiresPremiumModifier(feature: feature, entitlement: entitlement))
    }
}

#Preview("Free, bloqueado") {
    Button("Ajustar plano") {}
        .padding()
        .requiresPremium(feature: .ajustarPlano, entitlement: MockEntitlementService.free)
}

#Preview("Premium, liberado") {
    Button("Ajustar plano") {}
        .padding()
        .requiresPremium(feature: .ajustarPlano, entitlement: MockEntitlementService.premium)
}
