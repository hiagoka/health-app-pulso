import RevenueCat
import RevenueCatUI
import SwiftUI

/// Sheet do paywall. Usa o `PaywallView` do RevenueCatUI, que renderiza o
/// desenho feito no Paywall Builder do painel do RevenueCat, benefícios,
/// plano anual em destaque, teste grátis, botão de Restaurar compras e os
/// links de Termos e Privacidade. Nada disso é hardcoded aqui.
struct PaywallSheetView: View {
    let onDismiss: () -> Void

    var body: some View {
        PaywallView(displayCloseButton: true)
            .onPurchaseCompleted { _ in onDismiss() }
            .onRestoreCompleted { _ in onDismiss() }
            .onRequestedDismissal { onDismiss() }
    }
}

#Preview {
    // Sem uma REVENUECAT_API_KEY real configurada, o painel não consegue
    // buscar a offering e o próprio PaywallView mostra o estado de erro
    // dele — comportamento esperado no Preview, não um bug.
    if !Purchases.isConfigured {
        Purchases.configure(withAPIKey: "preview_placeholder_key")
    }
    return PaywallSheetView(onDismiss: {})
}
