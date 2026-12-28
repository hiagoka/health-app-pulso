import Functions
import Observation
import RevenueCat
import SwiftData

/// Raiz de injeção de dependências. Repositories e Services são criados aqui
/// e entregues às Features via `Environment` ou `init`. Único lugar do app
/// onde a criação de dependências concretas é permitida.
@MainActor
@Observable
final class AppContainer {
    let onboardingRepository: any OnboardingRepository
    let planRepository: any PlanRepository
    let workoutSessionRepository: any WorkoutSessionRepository
    let syncService: any SyncService
    let entitlementService: any EntitlementService

    init(
        onboardingRepository: any OnboardingRepository,
        planRepository: any PlanRepository,
        workoutSessionRepository: any WorkoutSessionRepository,
        syncService: any SyncService,
        entitlementService: any EntitlementService
    ) {
        self.onboardingRepository = onboardingRepository
        self.planRepository = planRepository
        self.workoutSessionRepository = workoutSessionRepository
        self.syncService = syncService
        self.entitlementService = entitlementService
    }

    /// Container de produção, com o SwiftData salvo em disco e a Edge
    /// Function real via `supabase-swift`.
    static func live() throws -> AppContainer {
        let appUserID = AppUserID.current()

        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: RevenueCatEnvironment.apiKey, appUserID: appUserID)

        let modelContainer = try ModelContainer(
            for: OnboardingRecord.self, PlanRecord.self, WorkoutSessionRecord.self, OutboxEntry.self
        )
        let functionsClient = FunctionsClient(
            url: SupabaseEnvironment.functionsURL,
            headers: [
                "apikey": SupabaseEnvironment.anonKey,
                "Authorization": "Bearer \(SupabaseEnvironment.anonKey)",
            ]
        )
        let outbox = SwiftDataOutboxQueue(modelContainer: modelContainer)
        let syncService = NetworkSyncService(
            outbox: outbox,
            remote: SupabaseWorkoutSyncRemoteDataSource(client: functionsClient, appUserID: appUserID),
            network: PathNetworkMonitor()
        )
        return AppContainer(
            onboardingRepository: SwiftDataOnboardingRepository(modelContainer: modelContainer),
            planRepository: RemotePlanRepository(
                remote: SupabaseGeneratePlanRemoteDataSource(client: functionsClient, appUserID: appUserID),
                adjustRemote: SupabaseAdjustPlanRemoteDataSource(client: functionsClient, appUserID: appUserID),
                substituteRemote: SupabaseSubstituteExerciseRemoteDataSource(
                    client: functionsClient, appUserID: appUserID
                ),
                modelContainer: modelContainer
            ),
            workoutSessionRepository: SwiftDataWorkoutSessionRepository(
                modelContainer: modelContainer, outbox: outbox, syncService: syncService
            ),
            syncService: syncService,
            entitlementService: RevenueCatEntitlementService()
        )
    }

    /// Container com mocks, para Previews.
    static func preview(onboarding: OnboardingData? = nil, plano: Plano? = nil, isPremium: Bool = false) -> AppContainer {
        AppContainer(
            onboardingRepository: MockOnboardingRepository(stored: onboarding),
            planRepository: MockPlanRepository(stored: plano),
            workoutSessionRepository: MockWorkoutSessionRepository(),
            syncService: MockSyncService(),
            entitlementService: MockEntitlementService(isPremium: isPremium)
        )
    }
}
