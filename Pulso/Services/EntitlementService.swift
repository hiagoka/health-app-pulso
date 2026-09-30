/// Status de assinatura do usuário, observável pela UI. Implementações reais
/// mantêm um cache local para responder offline (ver
/// `RevenueCatEntitlementService`); `MockEntitlementService` cobre Previews
/// e testes.
@MainActor
protocol EntitlementService: AnyObject {
    var isPremium: Bool { get }

    /// Busca o status mais recente na fonte real. Erros são silenciosos: se
    /// falhar, `isPremium` continua com o último valor conhecido.
    func refresh() async
}

extension EntitlementService {
    var entitlement: Entitlement { isPremium ? .premium : .free }
}
