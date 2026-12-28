import Foundation
import Testing
import UserNotifications
@testable import Pulso

@MainActor
struct LocalRestNotifierTests {
    /// Faz o papel da central de notificações do iOS.
    @MainActor
    private final class Central {
        var autorizado = true
        /// Segura a resposta, como a pergunta de permissão na tela.
        var respondeu = true
        private(set) var pendente: UNNotificationRequest?
        private(set) var adicionados = 0

        var center: LocalRestNotifier.Center {
            LocalRestNotifier.Center(
                authorize: {
                    while !self.respondeu { await Task.yield() }
                    return self.autorizado
                },
                add: { self.pendente = $0; self.adicionados += 1 },
                removePending: { self.pendente = nil },
                removeDelivered: {}
            )
        }
    }

    private let inicio = Date(timeIntervalSince1970: 1_000_000)

    private func esperar() async {
        try? await Task.sleep(for: .milliseconds(30))
    }

    @Test func agendaParaOFimDoDescanso() async throws {
        let central = Central()
        let sut = LocalRestNotifier(center: central.center, now: { inicio })
        sut.agendar(terminaEm: inicio + 90, mensagem: "Hora da série 2.")
        await esperar()

        let pedido = try #require(central.pendente)
        let trigger = try #require(pedido.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(trigger.timeInterval == 90)
        #expect(!trigger.repeats)
        #expect(pedido.content.body == "Hora da série 2.")
        #expect(pedido.content.sound != nil)
    }

    @Test func semPermissaoNaoAgenda() async {
        let central = Central()
        central.autorizado = false
        let sut = LocalRestNotifier(center: central.center, now: { inicio })
        sut.agendar(terminaEm: inicio + 90, mensagem: "")
        await esperar()
        #expect(central.adicionados == 0)
    }

    @Test func cancelarTiraOAvisoQueEstavaEsperando() async {
        let central = Central()
        let sut = LocalRestNotifier(center: central.center, now: { inicio })
        sut.agendar(terminaEm: inicio + 90, mensagem: "")
        await esperar()
        sut.cancelar()
        #expect(central.pendente == nil)
    }

    @Test func pularComAPerguntaNaTelaNaoAgendaDepois() async {
        let central = Central()
        central.respondeu = false
        let sut = LocalRestNotifier(center: central.center, now: { inicio })
        sut.agendar(terminaEm: inicio + 90, mensagem: "")
        await esperar()
        sut.cancelar()
        central.respondeu = true
        await esperar()
        #expect(central.adicionados == 0)
    }

    @Test func soODescansoMaisNovoVale() async {
        let central = Central()
        central.respondeu = false
        let sut = LocalRestNotifier(center: central.center, now: { inicio })
        sut.agendar(terminaEm: inicio + 60, mensagem: "antigo")
        sut.agendar(terminaEm: inicio + 90, mensagem: "novo")
        central.respondeu = true
        await esperar()
        #expect(central.adicionados == 1)
        #expect(central.pendente?.content.body == "novo")
    }

    @Test func permissaoDadaDepoisDoFimNaoAvisa() async {
        let central = Central()
        let sut = LocalRestNotifier(center: central.center, now: { inicio + 91 })
        sut.agendar(terminaEm: inicio + 90, mensagem: "")
        await esperar()
        #expect(central.adicionados == 0)
    }
}
