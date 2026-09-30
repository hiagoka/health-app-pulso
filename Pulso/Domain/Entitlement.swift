/// Status de assinatura do usuário. A fonte da verdade real vive no
/// RevenueCat (ver `Services/EntitlementService.swift`); este enum é só o
/// modelo puro de domínio, sem nenhuma dependência do SDK.
enum Entitlement: Equatable {
    case free
    case premium
}
