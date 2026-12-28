import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct SwiftDataWorkoutSessionRepositoryTests {
    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: WorkoutSessionRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func registro(_ numero: Int, exercicioId: String = "ex-1") -> RegistroSerie {
        RegistroSerie(id: "r\(numero)", exercicioId: exercicioId, numero: numero, cargaKg: 40, repeticoes: 10, rpe: 7, completedAt: .now)
    }

    @Test func semSessaoAtivaActiveSessionDevolveNil() async throws {
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: MockOutboxQueue())
        #expect(try await repository.activeSession(diaIndex: 1) == nil)
    }

    @Test func startCriaSessaoEEnfileiraNaOutbox() async throws {
        let outbox = MockOutboxQueue()
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: outbox)
        let sessao = try await repository.start(diaIndex: 2)

        #expect(sessao.diaIndex == 2)
        #expect(sessao.registros.isEmpty)
        #expect(try await repository.activeSession(diaIndex: 2) == sessao)
        #expect(outbox.entries.count == 1)
        #expect(outbox.entries.first?.sessionId == sessao.id)
    }

    @Test func startDeNovoNoMesmoDiaRetomaASessaoExistente() async throws {
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: MockOutboxQueue())
        let primeira = try await repository.start(diaIndex: 1)
        let segunda = try await repository.start(diaIndex: 1)
        #expect(primeira.id == segunda.id)
    }

    @Test func sessaoAbandonadaNaoERetomada() async throws {
        let container = try makeContainer()
        let antiga = SessaoTreino(
            id: "antiga", diaIndex: 1, iniciadaEm: .now.addingTimeInterval(-SessaoTreino.validadeEmAndamento - 60),
            concluidaEm: nil, registros: [registro(1)]
        )
        container.mainContext.insert(WorkoutSessionRecord(from: antiga))
        try container.mainContext.save()
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: container, outbox: MockOutboxQueue())

        #expect(try await repository.activeSession(diaIndex: 1) == nil)
        let nova = try await repository.start(diaIndex: 1)
        #expect(nova.id != "antiga")
        #expect(nova.registros.isEmpty)
    }

    @Test func logSerieAdicionaERegistraNovaEntradaNaOutbox() async throws {
        let outbox = MockOutboxQueue()
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: outbox)
        let sessao = try await repository.start(diaIndex: 1)

        let atualizada = try await repository.logSerie(registro(1), in: sessao.id)

        #expect(atualizada.registros.count == 1)
        #expect(outbox.entries.count == 2) // start + logSerie
        let payload = try WorkoutJSON.decoder.decode(SessaoTreino.self, from: outbox.entries.last!.payload)
        #expect(payload.registros.count == 1)
    }

    @Test func logSerieComMesmoNumeroSubstituiEmVezDeDuplicar() async throws {
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: MockOutboxQueue())
        let sessao = try await repository.start(diaIndex: 1)
        _ = try await repository.logSerie(registro(1), in: sessao.id)

        var refeito = registro(1)
        refeito.cargaKg = 45
        let atualizada = try await repository.logSerie(refeito, in: sessao.id)

        #expect(atualizada.registros.count == 1)
        #expect(atualizada.registros.first?.cargaKg == 45)
    }

    @Test func completeSessionMarcaConcluidaEEnfileira() async throws {
        let outbox = MockOutboxQueue()
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: outbox)
        let sessao = try await repository.start(diaIndex: 1)

        let concluida = try await repository.completeSession(sessao.id)

        #expect(concluida.concluida)
        #expect(try await repository.activeSession(diaIndex: 1) == nil)
        #expect(outbox.entries.count == 2) // start + complete
    }

    @Test func recentSessionsSoTrazConcluidasMaisRecentesPrimeiro() async throws {
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: MockOutboxQueue())
        let s1 = try await repository.start(diaIndex: 1)
        _ = try await repository.completeSession(s1.id)
        let s2 = try await repository.start(diaIndex: 2)

        let recentes = try await repository.recentSessions(limit: 10)
        #expect(recentes.count == 1)
        #expect(recentes.first?.id == s1.id)
        #expect(recentes.first { $0.id == s2.id } == nil)
    }

    @Test func mutarSessaoDesconhecidaLancaErro() async throws {
        let repository = SwiftDataWorkoutSessionRepository(modelContainer: try makeContainer(), outbox: MockOutboxQueue())
        await #expect(throws: WorkoutSessionError.self) {
            try await repository.logSerie(registro(1), in: "não existe")
        }
    }

    /// Achado real ao testar no simulador: sem isso, uma sessão criada com o
    /// Wi-Fi já ligado o tempo todo nunca sincronizava, porque
    /// `NWPathMonitor` só reage a MUDANÇAS de conectividade, e nenhuma
    /// ocorria durante o treino inteiro.
    @Test func cadaMutacaoCutucaOSyncServiceAlemDeEnfileirar() async throws {
        let syncService = MockSyncService()
        let repository = SwiftDataWorkoutSessionRepository(
            modelContainer: try makeContainer(), outbox: MockOutboxQueue(), syncService: syncService
        )

        let sessao = try await repository.start(diaIndex: 1)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(syncService.syncNowCallCount == 1)

        _ = try await repository.logSerie(registro(1), in: sessao.id)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(syncService.syncNowCallCount == 2)
    }
}
