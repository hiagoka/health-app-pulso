import Auth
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
    let identityService: any IdentityService
    let restNotifier: any RestNotifier

    init(
        onboardingRepository: any OnboardingRepository,
        planRepository: any PlanRepository,
        workoutSessionRepository: any WorkoutSessionRepository,
        syncService: any SyncService,
        entitlementService: any EntitlementService,
        identityService: any IdentityService,
        restNotifier: any RestNotifier
    ) {
        self.onboardingRepository = onboardingRepository
        self.planRepository = planRepository
        self.workoutSessionRepository = workoutSessionRepository
        self.syncService = syncService
        self.entitlementService = entitlementService
        self.identityService = identityService
        self.restNotifier = restNotifier
    }

    /// Container de produção, com o SwiftData salvo em disco e a Edge
    /// Function real via `supabase-swift`.
    static func live() throws -> AppContainer {
        let authClient = AuthClient(
            url: SupabaseEnvironment.authURL,
            headers: ["apikey": SupabaseEnvironment.anonKey],
            storageKey: SupabaseEnvironment.sessionKey(for: SupabaseEnvironment.authURL),
            localStorage: KeychainLocalStorage(),
            // A sessão se renova sozinha quando alguém pede o token.
            autoRefreshToken: false
        )

        // Sem sessão ainda (primeira abertura), a RevenueCat começa com um id
        // provisório, trocado assim que o login anônimo terminar.
        Purchases.logLevel = .warn
        Purchases.configure(
            withAPIKey: RevenueCatEnvironment.apiKey,
            appUserID: authClient.currentUser.map { SupabaseIdentityService.userID(of: $0) }
        )
        let identityService = SupabaseIdentityService(client: authClient) { userID in
            await RevenueCatEntitlementService.link(userID: userID)
        }

        let modelContainer = try ModelContainer(
            for: OnboardingRecord.self, PlanRecord.self, WorkoutSessionRecord.self, OutboxEntry.self
        )
        let functionsClient = FunctionsClient.authenticated(
            url: SupabaseEnvironment.functionsURL,
            anonKey: SupabaseEnvironment.anonKey,
            identityService: identityService
        )
        let outbox = SwiftDataOutboxQueue(modelContainer: modelContainer)
        let syncService = NetworkSyncService(
            outbox: outbox,
            remote: SupabaseWorkoutSyncRemoteDataSource(client: functionsClient),
            network: PathNetworkMonitor()
        )
        return AppContainer(
            onboardingRepository: SwiftDataOnboardingRepository(modelContainer: modelContainer),
            planRepository: RemotePlanRepository(
                remote: SupabaseGeneratePlanRemoteDataSource(client: functionsClient),
                adjustRemote: SupabaseAdjustPlanRemoteDataSource(client: functionsClient),
                substituteRemote: SupabaseSubstituteExerciseRemoteDataSource(client: functionsClient),
                modelContainer: modelContainer
            ),
            workoutSessionRepository: SwiftDataWorkoutSessionRepository(
                modelContainer: modelContainer, outbox: outbox, syncService: syncService
            ),
            syncService: syncService,
            entitlementService: RevenueCatEntitlementService(),
            identityService: identityService,
            restNotifier: LocalRestNotifier()
        )
    }

    /// Container com mocks, para Previews.
    static func preview(onboarding: OnboardingData? = nil, plano: Plano? = nil, isPremium: Bool = false) -> AppContainer {
        AppContainer(
            onboardingRepository: MockOnboardingRepository(stored: onboarding),
            planRepository: MockPlanRepository(stored: plano),
            workoutSessionRepository: MockWorkoutSessionRepository(),
            syncService: MockSyncService(),
            entitlementService: MockEntitlementService(isPremium: isPremium),
            identityService: MockIdentityService(),
            restNotifier: MockRestNotifier()
        )
    }
}
