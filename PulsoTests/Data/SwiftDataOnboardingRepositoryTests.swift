import Foundation
import SwiftData
import Testing
@testable import Pulso

@MainActor
struct SwiftDataOnboardingRepositoryTests {
    private let exemplo = OnboardingData(
        objetivo: .ganhoMassa, nivel: .intermediario, diasDisponiveis: 4,
        equipamento: [.halteres, .barraAnilhas]
    )

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: OnboardingRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func loadSemDadosDevolveNil() async throws {
        let repository = SwiftDataOnboardingRepository(modelContainer: try makeContainer())
        #expect(try await repository.load() == nil)
    }

    @Test func saveELoadFazemRoundTrip() async throws {
        let repository = SwiftDataOnboardingRepository(modelContainer: try makeContainer())
        try await repository.save(exemplo)
        #expect(try await repository.load() == exemplo)
    }

    @Test func saveDeNovoSubstituiEmVezDeDuplicar() async throws {
        let container = try makeContainer()
        let repository = SwiftDataOnboardingRepository(modelContainer: container)
        try await repository.save(exemplo)
        var novo = exemplo
        novo.objetivo = .forca
        novo.equipamento = [.kettlebell]
        novo.pesoKg = 71.5
        novo.dor = "Dor no ombro"
        try await repository.save(novo)

        #expect(try await repository.load() == novo)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<OnboardingRecord>()) == 1)
    }

    @Test func preservaAOrdemDoEquipamento() async throws {
        let repository = SwiftDataOnboardingRepository(modelContainer: try makeContainer())
        var data = exemplo
        data.equipamento = [.kettlebell, .nenhum, .halteres]
        try await repository.save(data)
        #expect(try await repository.load()?.equipamento == [.kettlebell, .nenhum, .halteres])
    }

    @Test func registroComValorDesconhecidoLancaErroTipado() async throws {
        let container = try makeContainer()
        let record = OnboardingRecord(from: exemplo)
        record.objetivo = "valor_que_nao_existe"
        container.mainContext.insert(record)
        try container.mainContext.save()

        let repository = SwiftDataOnboardingRepository(modelContainer: container)
        await #expect(throws: OnboardingRepositoryError.self) {
            try await repository.load()
        }
    }

    @Test func mockGuardaEContaSalvamentos() async throws {
        let mock = MockOnboardingRepository()
        try await mock.save(exemplo)
        #expect(try await mock.load() == exemplo)
        #expect(mock.saveCount == 1)
    }
}
