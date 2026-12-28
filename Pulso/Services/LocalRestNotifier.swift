import UserNotifications

/// Aviso por notificação local, sem servidor. Com o app aberto o iOS não a
/// mostra, e quem avisa é a vibração da tela do treino.
///
/// A permissão é pedida no primeiro descanso, quando o motivo fica claro. Quem
/// recusa segue usando o contador normalmente.
@MainActor
final class LocalRestNotifier: RestNotifier {
    static let identifier = "descanso-terminado"

    /// O que esta classe usa do `UNUserNotificationCenter`, trocável nos testes.
    struct Center {
        var authorize: @MainActor () async -> Bool
        var add: @MainActor (UNNotificationRequest) -> Void
        var removePending: @MainActor () -> Void
        var removeDelivered: @MainActor () -> Void

        static var system: Center {
            Center(
                authorize: {
                    (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true
                },
                add: { UNUserNotificationCenter.current().add($0, withCompletionHandler: nil) },
                removePending: {
                    UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
                },
                removeDelivered: {
                    UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [identifier])
                }
            )
        }
    }

    private let center: Center
    private let now: () -> Date
    /// O descanso que ainda vale. A pessoa pode pular ou registrar outra série
    /// enquanto a pergunta de permissão está na tela.
    private var pedidoAtual: UUID?

    init(center: Center = .system, now: @escaping () -> Date = { .now }) {
        self.center = center
        self.now = now
    }

    func agendar(terminaEm: Date, mensagem: String) {
        cancelar()
        let pedido = UUID()
        pedidoAtual = pedido
        Task {
            let autorizado = await center.authorize()
            guard autorizado, pedidoAtual == pedido else { return }
            let faltam = terminaEm.timeIntervalSince(now())
            guard faltam > 0 else { return }

            let content = UNMutableNotificationContent()
            content.title = String(localized: "Descanso terminado")
            content.body = mensagem
            content.sound = .default
            center.add(UNNotificationRequest(
                identifier: Self.identifier,
                content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: faltam, repeats: false)
            ))
        }
    }

    func cancelar() {
        pedidoAtual = nil
        center.removePending()
        center.removeDelivered()
    }

    func limparEntregues() {
        center.removeDelivered()
    }
}
