import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct NetworkSyncServiceTests {
    private func sessao(id: String) -> SessaoTreino {
        SessaoTreino(id: id, diaIndex: 1, iniciadaEm: .now, concluidaEm: nil, registros: [])
    }

    private func makeService(
        outbox: MockOutboxQueue = MockOutboxQueue(),
        remote: MockWorkoutSyncRemoteDataSource = MockWorkoutSyncRemoteDataSource(),
        network: MockNetworkMonitor = MockNetworkMonitor()
    ) -> (NetworkSyncService, MockOutboxQueue, MockWorkoutSyncRemoteDataSource, MockNetworkMonitor) {
        let service = NetworkSyncService(outbox: outbox, remote: remote, network: network)
        return (service, outbox, remote, network)
    }

    @Test func filaVaziaNaoChamaORemoto() async throws {
        let (service, _, remote, _) = makeService()
        await service.syncNow()
        #expect(remote.synced.isEmpty)
    }

    @Test func drenaPendentesEMarcaSincronizadoEmSucesso() async throws {
        let (service, outbox, remote, _) = makeService()
        try await outbox.enqueue(sessionId: "s1", payload: WorkoutJSON.encoder.encode(sessao(id: "s1")))
        try await outbox.enqueue(sessionId: "s2", payload: WorkoutJSON.encoder.encode(sessao(id: "s2")))

        await service.syncNow()

        #expect(remote.synced.map(\.id).sorted() == ["s1", "s2"])
        #expect(try await outbox.pending().isEmpty)
        #expect(outbox.syncedIds.count == 2)
    }

    @Test func itemQueFalhaContinuaPendenteEComErroRegistrado() async throws {
        let (service, outbox, remote, _) = makeService()
        remote.failWith = WorkoutSyncError.semConexao
        try await outbox.enqueue(sessionId: "s1", payload: WorkoutJSON.encoder.encode(sessao(id: "s1")))

        await service.syncNow()

        let pendentes = try await outbox.pending()
        #expect(pendentes.count == 1)
        #expect(pendentes.first?.attempts == 1)
        #expect(pendentes.first?.lastError != nil)
        #expect(outbox.syncedIds.isEmpty)
    }

    @Test func umItemComFalhaNaoImpedeOsOutrosDeSincronizarNaMesmaPassada() async throws {
        final class RemoteQueFalhaSoParaUmId: WorkoutSyncRemoteDataSource, @unchecked Sendable {
            let idQueFalha: String
            private(set) var synced: [String] = []
            init(idQueFalha: String) { self.idQueFalha = idQueFalha }
            func sync(_ sessao: SessaoTreino) async throws {
                if sessao.id == idQueFalha { throw WorkoutSyncError.desconhecido }
                synced.append(sessao.id)
            }
        }

        let outbox = MockOutboxQueue()
        try await outbox.enqueue(sessionId: "falha", payload: WorkoutJSON.encoder.encode(sessao(id: "falha")))
        try await outbox.enqueue(sessionId: "ok", payload: WorkoutJSON.encoder.encode(sessao(id: "ok")))
        let remote = RemoteQueFalhaSoParaUmId(idQueFalha: "falha")
        let service = NetworkSyncService(outbox: outbox, remote: remote, network: MockNetworkMonitor())

        await service.syncNow()

        #expect(remote.synced == ["ok"])
        let pendentes = try await outbox.pending()
        #expect(pendentes.map(\.sessionId) == ["falha"])
    }

    @Test func reconectarDisparaUmaSincronizacao() async throws {
        let (service, outbox, remote, network) = makeService()
        try await outbox.enqueue(sessionId: "s1", payload: WorkoutJSON.encoder.encode(sessao(id: "s1")))

        service.start()
        #expect(network.startCalled)
        network.simulate(online: true)

        // syncNow roda numa Task disparada pelo handler; dá um instante pra ela terminar.
        for _ in 0..<20 where remote.synced.isEmpty {
            try? await Task.sleep(for: .milliseconds(10))
        }

        #expect(remote.synced.map(\.id) == ["s1"])
    }

    @Test func ficarOfflineNaoDisparaSincronizacao() async throws {
        let (service, _, remote, network) = makeService()
        service.start()
        network.simulate(online: false)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(remote.synced.isEmpty)
    }

    @Test func syncNowConcorrenteNaoRodaEmParaleloDuasVezes() async throws {
        actor Contador {
            private(set) var chamadas = 0
            func incrementar() { chamadas += 1 }
        }
        let contador = Contador()

        final class LentoRemote: WorkoutSyncRemoteDataSource, @unchecked Sendable {
            let contador: Contador
            init(contador: Contador) { self.contador = contador }
            func sync(_ sessao: SessaoTreino) async throws {
                await contador.incrementar()
                try? await Task.sleep(for: .milliseconds(50))
            }
        }

        let outbox = MockOutboxQueue()
        try await outbox.enqueue(sessionId: "s1", payload: WorkoutJSON.encoder.encode(sessao(id: "s1")))
        let service = NetworkSyncService(outbox: outbox, remote: LentoRemote(contador: contador), network: MockNetworkMonitor())

        async let primeira: () = service.syncNow()
        async let segunda: () = service.syncNow()
        _ = await (primeira, segunda)

        #expect(await contador.chamadas == 1)
    }

    /// Faz o papel do servidor: guarda a última foto recebida de cada sessão,
    /// como o upsert por id faz no Postgres.
    @MainActor
    private final class ServidorFake: WorkoutSyncRemoteDataSource {
        private(set) var estado: [String: SessaoTreino] = [:]
        private(set) var chamadas = 0
        var falhasRestantes = 0
        /// Roda uma única vez, com a primeira chamada ainda em andamento.
        var duranteAPrimeiraChamada: (() async throws -> Void)?

        func sync(_ sessao: SessaoTreino) async throws {
            chamadas += 1
            if let acao = duranteAPrimeiraChamada {
                duranteAPrimeiraChamada = nil
                try await acao()
            }
            if falhasRestantes > 0 {
                falhasRestantes -= 1
                throw WorkoutSyncError.semConexao
            }
            estado[sessao.id] = sessao
        }
    }

    private func foto(concluida: Bool) throws -> Data {
        var sessao = sessao(id: "s1")
        if concluida { sessao.concluidaEm = .now }
        return try WorkoutJSON.encoder.encode(sessao)
    }

    @Test func fotoAntigaQueFalhouNaoSobrescreveOTreinoConcluido() async throws {
        let outbox = MockOutboxQueue()
        let servidor = ServidorFake()
        servidor.falhasRestantes = 1
        let service = NetworkSyncService(outbox: outbox, remote: servidor, network: MockNetworkMonitor())
        try await outbox.enqueue(sessionId: "s1", payload: foto(concluida: false))
        try await outbox.enqueue(sessionId: "s1", payload: foto(concluida: true))

        await service.syncNow()
        await service.syncNow()

        #expect(servidor.estado["s1"]?.concluidaEm != nil)
        #expect(try await outbox.pending().isEmpty)
    }

    @Test func enviaSoAFotoMaisNovaDeCadaSessao() async throws {
        let outbox = MockOutboxQueue()
        let servidor = ServidorFake()
        let service = NetworkSyncService(outbox: outbox, remote: servidor, network: MockNetworkMonitor())
        try await outbox.enqueue(sessionId: "s1", payload: foto(concluida: false))
        try await outbox.enqueue(sessionId: "s1", payload: foto(concluida: true))

        await service.syncNow()

        #expect(servidor.chamadas == 1)
        #expect(servidor.estado["s1"]?.concluidaEm != nil)
        #expect(try await outbox.pending().isEmpty)
    }

    @Test func syncNowDuranteOutroEnviaAFotoQueChegouNoMeio() async throws {
        let outbox = MockOutboxQueue()
        let servidor = ServidorFake()
        let service = NetworkSyncService(outbox: outbox, remote: servidor, network: MockNetworkMonitor())
        try await outbox.enqueue(sessionId: "s1", payload: foto(concluida: false))
        let concluida = try foto(concluida: true)
        servidor.duranteAPrimeiraChamada = {
            try await outbox.enqueue(sessionId: "s1", payload: concluida)
            await service.syncNow()
        }

        await service.syncNow()

        #expect(servidor.estado["s1"]?.concluidaEm != nil)
        #expect(try await outbox.pending().isEmpty)
    }

    @Test func relogioAtrasadoNaoFazAFotoNovaParecerAntiga() async throws {
        let container = try ModelContainer(
            for: OutboxEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let outbox = SwiftDataOutboxQueue(modelContainer: container)
        container.mainContext.insert(
            OutboxEntry(sessionId: "s1", payload: Data("antiga".utf8), createdAt: .now.addingTimeInterval(60))
        )
        try container.mainContext.save()

        try await outbox.enqueue(sessionId: "s1", payload: Data("nova".utf8))

        #expect(try await outbox.pending().last?.payload == Data("nova".utf8))
    }
}
