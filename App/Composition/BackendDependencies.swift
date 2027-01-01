import AuthFeature
import AuthService
import EntitlementService
import Foundation
import Networking
import OnsarjCore
import OnsarjDomain
import PlaceService
import RoutePlanningService
import SavedPlacesService
import StationService
import Storage
import TripService
import VehicleService

/// Backend bağlantısı: oturum, telefonla giriş, hesap, açılış yapılandırması, araç kataloğu, garaj, şarj istasyonları,
/// şarj ağları, rota tercihleri ve yer araması.
///
/// Adres Info.plist'teki `ONSARJ_API_BASE_URL`'den okunur; boş ya da geçersizse Debug'da açılışta `assertionFailure`,
/// Release'de istekler `APIError.configurationMissing` ile biter. İki istemci vardır: kimlik uç noktalarının
/// token'sız istemcisi (oturum yöneticisinin kendisi kullanır, yenileme döngüye girmez) ve oturumun token'ını
/// gönderen istemci (diğer her istek; `403 registration_required` sinyali buradan gelir).
///
/// Debug'da `-onsarjBackend fixture` ağa çıkmayan istemciyi seçer (UI testleri); bu kipte adres denetlenmez, oturum
/// bellekte tutulur, Keychain'e yazılmaz. Fixture argümanları:
/// - `-onsarjAuthScenario newUser|existingUser|registered` (`FixtureAuthBackend.Scenario`);
/// - `-onsarjConsentScenario current|outdated`: kayıtlı hesapların şartları güncel ya da eski sürümde kabul etmiş
///   olması (`FixtureAuthBackend.ConsentScenario`);
/// - `-onsarjSkipOnboarding YES`: karşılama seçimi yapılmış sayılır (karşılamayı sınamayan UI testleri);
/// - `-onsarjResetOnboarding YES`: açılışta karşılama seçimi sıfırlanır (karşılamayı sınayan UI testinin ilk açılışı);
/// - `-onsarjFixtureScenario default|noImage|noVehicles|failure`: garajın hali (`FixtureScenario`);
/// - `-onsarjStationScenario dense`: 2400 istasyonluk yoğun veri (`FixtureStationScenario`); varsayılan elle yazılmış
///   liste;
/// - `-onsarjResetRoutePreferences YES`: açılışta rota tercihleri sıfırlanır, fixture backend'deki kayıt ve cihazdaki
///   kayıt (kalıcılığı sınayan UI testinin ilk açılışı; simülatörün verisine elle dokunulmaz);
/// - `-onsarjRouteScenario default|unreachable|slow|evening|failed|rateLimited`: plan sunucusunun hali
///   (`FixtureRoutePlanScenario`);
/// - `-onsarjJourneyScenario unfinished`: açılışta yarım kalmış bir yolculuk hazırlanır (`FixtureJourneySeed`).
struct BackendDependencies: Sendable {
    /// Tek oturum yöneticisi. İstem dışı biten oturum `session.endings` ile bildirilir.
    let session: SessionManager
    /// Oturumun token'ını gönderen istemci.
    let client: APIClient
    /// Açılış yapılandırması ve özellik bayrakları (K-14).
    let appConfig: any AppConfigProviding
    /// Karşılama seçimi (K-30).
    let onboarding: OnboardingChoiceStore
    /// Telefonla kayıt ve giriş.
    let phoneSignIn: any PhoneSignIn
    /// Kayıtlı kullanıcının hesabı.
    let accountRepository: any AccountRepository
    /// Rıza kayıtları (`/me/consents`).
    let consentRepository: any ConsentRepository
    /// Oturumun garajı (`/me/vehicles`) ve sürüş profilleri.
    let vehicleRepository: any VehicleRepository
    /// Araç kataloğu (`/vehicle-catalog`); yanıtlar bellekte tutulur.
    let vehicleCatalog: any VehicleCatalog
    /// Şarj istasyonları: harita, yakındakiler ve detay (`/stations`).
    let stationRepository: any StationRepository
    /// Şarj ağları (`/charging-networks`).
    let chargingNetworkCatalog: any ChargingNetworkCatalog
    /// Favori istasyonlar (`/me/favorites`).
    let favoriteStations: any FavoriteStations
    /// İstasyon oyları (`/stations/{id}/rating`).
    let stationRating: any StationRating
    /// Şarj sonucu (`/stations/{id}/charge-feedback`).
    let chargeFeedback: any ChargeFeedbackSending
    /// Rota tercihleri (`/me/route-preferences`); kalıcı kaçınılan istasyonlar cihazda.
    let routePreferencesStore: any RoutePreferencesStoring
    /// Yer araması (`/places`). Tek örnek: aynı anda tek arama sayfası açıktır, oturum belirteci paylaşılmaz.
    let placeSearch: any PlaceSearching
    /// Bir noktanın çevresindeki belirli türdeki yerler (`/places/categories/{category}`); oturumsuz, ayrı örnek.
    let placeCategories: any PlaceCategorySearching
    /// Haritada dokunulan yerin ayrıntısı (`/places/details`); saklanmaz.
    let placeDetails: any PlaceDetailsProviding
    /// Kayıtlı yerler (`/me/saved-places`).
    let savedPlaces: any SavedPlaces
    /// `-onsarjBackend fixture` kipi mi (yalnızca Debug'da `true` olabilir).
    private let isFixture: Bool

    /// Açılışta `-onsarjBackend fixture` istendi mi (UI testleri); Release'de her zaman `false`.
    static var isFixtureRequested: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: backendKey) == fixtureBackendValue
        #else
        false
        #endif
    }

    /// `-onsarjBackend` argümanının `UserDefaults` anahtarı ve fixture değeri.
    private static let backendKey = "onsarjBackend"
    private static let fixtureBackendValue = "fixture"

    /// - Parameter fixtureImages: Fixture kipinde görsellerin (araç görseli, ağ logoları) adlarına göre yerel
    ///   adresleri; yalnızca o kipte çağrılır.
    @MainActor
    static func make(fixtureImages: () -> [String: URL]) -> BackendDependencies {
        #if DEBUG
        if isFixtureRequested {
            return makeFixture(images: fixtureImages())
        }
        #endif
        let configuration = APIConfiguration.fromInfoPlist()
        let session = SessionManager(
            store: KeychainSessionStore(), client: APIClient(configuration: configuration, locale: interfaceLocale))
        let client = APIClient(configuration: configuration, tokens: session, locale: interfaceLocale)
        return BackendDependencies(
            session: session, client: client, onboarding: OnboardingChoiceStore(),
            appConfig: RemoteAppConfigProvider(client: client),
            vehicleRepository: RemoteVehicleRepository(client: client),
            stationRepository: RemoteStationRepository(client: client),
            chargingNetworkCatalog: RemoteChargingNetworkCatalog(client: client),
            localRoutePreferences: UserDefaultsRoutePreferencesStore(), isFixture: false)
    }

    private init(
        session: SessionManager,
        client: APIClient,
        onboarding: OnboardingChoiceStore,
        appConfig: any AppConfigProviding,
        vehicleRepository: any VehicleRepository,
        stationRepository: any StationRepository,
        chargingNetworkCatalog: any ChargingNetworkCatalog,
        localRoutePreferences: UserDefaultsRoutePreferencesStore,
        isFixture: Bool
    ) {
        self.isFixture = isFixture
        self.session = session
        self.client = client
        self.onboarding = onboarding
        self.appConfig = appConfig
        self.vehicleRepository = vehicleRepository
        self.stationRepository = stationRepository
        self.chargingNetworkCatalog = chargingNetworkCatalog
        favoriteStations = Self.favoriteStations(client: client, isFixture: isFixture)
        stationRating = RemoteStationRating(client: client)
        chargeFeedback = RemoteChargeFeedback(client: client)
        vehicleCatalog = RemoteVehicleCatalog(client: client)
        phoneSignIn = RemotePhoneSignIn(client: client, session: session, onboarding: onboarding)
        accountRepository = RemoteAccountRepository(client: client, session: session, onboarding: onboarding)
        consentRepository = RemoteConsentRepository(client: client)
        routePreferencesStore = RemoteRoutePreferencesStore(client: client, local: localRoutePreferences)
        placeSearch = RemotePlaceSearch(client: client)
        placeCategories = RemotePlaceSearch(client: client)
        placeDetails = RemotePlaceDetails(client: client)
        savedPlaces = RemoteSavedPlaces(client: client)
    }

    /// Şarj duraklı plan (`/plans`, SSE) ve kayıtlı planlar (`/me/saved-plans`). Fixture kipinde bellekteki plan
    /// sunucusu (`FixtureRoutePlanServer`): araç ve etkin profil `vehicles`'tan, gerçek bacaklar `estimator`'dan;
    /// senaryo `-onsarjRouteScenario default|unreachable|slow|evening|failed|rateLimited` (`FixtureRoutePlanScenario`).
    /// Kayıtlı planların fixture sunucusu (`FixtureSavedPlanBackend`) ve yolculukların fixture sunucusu
    /// (`FixtureJourneyBackend`) planları aynı sunucudan okur; fixture kipinde yolculuk kaydı bellekteki veritabanında.
    func planning(vehicles: any VehicleRepository, estimator: any RouteEstimating) -> PlanningServices {
        #if DEBUG
        if isFixture {
            let value = UserDefaults.standard.string(forKey: FixtureRoutePlanScenario.userDefaultsKey)
            let server = FixtureRoutePlanServer(
                vehicles: vehicles, estimator: estimator, scenario: FixtureRoutePlanScenario(value: value))
            let saved = FixtureSavedPlanBackend(planServer: server)
            let recent = FixtureRecentPlanBackend(planServer: server)
            let journeys = FixtureJourneyBackend(
                plans: { planID in await server.journeySummary(of: planID).map { FixtureJourneyPlan(summary: $0) } },
                forecasts: { planID, position in
                    await server.forecast(of: planID, at: position).map { FixtureJourneyForecast(plan: $0) }
                })
            let replans = server.replanRoutes(
                activePlan: { await journeys.activePlanID(of: $0) },
                onPending: { await journeys.setPendingPlan($0, for: $1) })
            let planClient = APIClient(
                configuration: FixtureTransport.configuration,
                transport: FixtureTransport(
                    routes: server.routes + saved.routes + recent.routes + journeys.routes + replans
                        + FixturePlacesAhead.routes(activePlan: { await journeys.activePlanID(of: $0) })),
                tokens: session,
                locale: Self.interfaceLocale)
            return PlanningServices(client: planClient, database: Self.localDatabase(inMemory: true))
        }
        #endif
        return PlanningServices(client: client, database: Self.localDatabase(inMemory: false))
    }

    /// Cihazdaki veritabanı (K-06). Dosya açılamazsa (disk dolu, bozuk dosya) yolculuk kaydı bu açılışta bellekte
    /// tutulur: navigasyon çalışır, yalnızca uygulama kapanınca yarım kalan yolculuk cihazdan okunamaz.
    private static func localDatabase(inMemory: Bool) -> LocalDatabase {
        if !inMemory {
            do {
                return try LocalDatabase.standard()
            } catch {
                Log(.journeys).error("Yerel veritabanı açılamadı: \(error.summary)")
            }
        }
        do {
            return try LocalDatabase.inMemory()
        } catch {
            // Bellekteki SQLite ancak süreç belleği tükendiğinde açılamaz; uygulama o noktada sürdürülemez.
            fatalError("Bellekteki veritabanı açılamadı: \(error.summary)")
        }
    }

    /// Fixture kipinde logolar yerel dosyadır; favori listesi onları kabul eden istemciyle çözülür.
    private static func favoriteStations(client: APIClient, isFixture: Bool) -> any FavoriteStations {
        #if DEBUG
        if isFixture { return RemoteFavoriteStations(fixtureClient: client) }
        #endif
        return RemoteFavoriteStations(client: client)
    }

    #if DEBUG
    private static let skipOnboardingKey = "onsarjSkipOnboarding"
    private static let resetOnboardingKey = "onsarjResetOnboarding"
    private static let fixtureOnboardingSuite = "onsarj.fixture.onboarding"
    private static let resetRoutePreferencesKey = "onsarjResetRoutePreferences"

    private static func makeFixture(images: [String: URL]) -> BackendDependencies {
        let defaults = UserDefaults.standard
        let auth = fixtureAuth()
        let vehicles = FixtureVehicleBackend(
            scenario: FixtureScenario(value: defaults.string(forKey: FixtureScenario.userDefaultsKey)),
            imageURL: images[FixtureImageExporter.vehicleImageName])
        let stations = FixtureStationBackend(
            scenario: FixtureStationScenario(value: defaults.string(forKey: FixtureStationScenario.userDefaultsKey)),
            resourceLookup: { images[$0] })
        let (routePreferences, localRoutePreferences) = fixtureRoutePreferences()
        let transport = FixtureTransport(
            routes: auth.routes + FixtureAppConfigBackend.routes + vehicles.routes + stations.routes
                + routePreferences.routes + FixturePlaceBackend().routes + FixtureSavedPlaceBackend().routes)
        let authClient = APIClient(
            configuration: FixtureTransport.configuration, transport: transport, locale: interfaceLocale)
        let session = SessionManager(store: InMemorySessionStore(auth.initialSession), client: authClient)
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: transport, tokens: session,
            locale: interfaceLocale)
        let onboarding = OnboardingChoiceStore(suiteName: fixtureOnboardingSuite)
        if defaults.bool(forKey: resetOnboardingKey) { onboarding.reset() }
        if defaults.bool(forKey: skipOnboardingKey) { onboarding.markCompleted() }
        return BackendDependencies(
            session: session, client: client, onboarding: onboarding,
            appConfig: RemoteAppConfigProvider(client: client, suiteName: FixtureAppConfigBackend.suiteName),
            vehicleRepository: RemoteVehicleRepository(fixtureClient: client),
            stationRepository: RemoteStationRepository(fixtureClient: client),
            chargingNetworkCatalog: RemoteChargingNetworkCatalog(fixtureClient: client),
            localRoutePreferences: localRoutePreferences, isFixture: true)
    }

    /// Kimlik fixture'ı; senaryo `-onsarjAuthScenario` ve `-onsarjConsentScenario` argümanlarından.
    private static func fixtureAuth() -> FixtureAuthBackend {
        let defaults = UserDefaults.standard
        return FixtureAuthBackend(
            scenario: FixtureAuthBackend.Scenario(
                value: defaults.string(forKey: FixtureAuthBackend.Scenario.userDefaultsKey)),
            consents: FixtureAuthBackend.ConsentScenario(
                value: defaults.string(forKey: FixtureAuthBackend.ConsentScenario.userDefaultsKey)))
    }

    /// Rota tercihlerinin fixture backend'i ve cihazdaki kaydı; `-onsarjResetRoutePreferences` ikisini de siler.
    private static func fixtureRoutePreferences() -> (FixtureRoutePreferencesBackend, UserDefaultsRoutePreferencesStore)
    {
        let backend = FixtureRoutePreferencesBackend()
        let local = UserDefaultsRoutePreferencesStore()
        if UserDefaults.standard.bool(forKey: resetRoutePreferencesKey) {
            backend.reset()
            local.reset()
        }
        return (backend, local)
    }
    #endif

    /// Açılışta bir kez: oturum ve yapılandırma birbirinden bağımsızdır, birlikte başlar. Oturum hazır olunca rota
    /// tercihleri okunur: cihazdaki eski kaydın geçişi burada yapılır, son bilinen değer bellekte hazır olur.
    /// Okunamazsa plan seçenekleri açılınca yeniden denenir.
    func start() async {
        async let session: Void = session.start()
        async let config: Void = appConfig.refresh()
        _ = await (session, config)
        _ = try? await routePreferencesStore.load()
    }

    /// İlk ekran; Keychain'deki oturumdan ve karşılama seçiminden, ağ beklemeden.
    var launchDestination: LaunchDestination {
        LaunchDestination(
            restored: session.restoredSession, onboardingCompleted: onboarding.isCompleted, now: .now)
    }

    /// Açılıştaki erişim, Keychain'deki oturumdan (ağ beklenmez); misafir mi kararı ilk yenilemeye kadar buna göre.
    var launchAccess: AccountAccess {
        AccountAccess(restored: session.restoredSession, now: .now)
    }

    /// Oturum istem dışı bittiğinde biten oturumun türü (tek dinleyici: `RootView`).
    var sessionEndings: AsyncStream<StoredSession.Kind> {
        session.endings
    }

    /// Bir istek `403 registration_required` aldı (tek dinleyici: `RootView`).
    var registrationRequiredSignals: AsyncStream<Void> {
        client.registrationRequired
    }

    /// "Misafir olarak devam et": seçim cihazda saklanır.
    func continueAsGuest() {
        onboarding.markCompleted()
    }

    /// Oturumun plan ve hesap için anlamı.
    func accountAccess() async -> AccountAccess {
        await AccountAccess(state: session.state, needsName: session.needsName)
    }

    /// Arayüzün dili; `Accept-Language` bununla gider (ekrandaki metinle sunucu mesajı aynı dilde olsun diye).
    private static var interfaceLocale: Locale {
        Locale(identifier: Bundle.main.preferredLocalizations.first ?? "tr")
    }
}

/// Plan servisleri: plan, kayıtlı planlar, yolculuklar ve navigasyon planının cihazdaki kopyası. Fixture kipinde
/// hepsi aynı bellek sunucusunu paylaşır; yolculuk kaydı ve plan kopyası aynı yerel veritabanındadır.
struct PlanningServices: Sendable {
    let planner: any RoutePlanning
    let savedPlans: any SavedPlans
    let recentPlans: any RecentPlans
    let journeys: any JourneyRepository
    let navigationPlans: any NavigationPlanStore
    let replanner: any JourneyReplanning
    /// Navigasyon sürerken yolculuğun canlı hali (`/journeys/{id}/events`, yoklama).
    let liveUpdates: any JourneyLiveUpdating
    /// Yolculuğun planında aracın önündeki yerler (`/journeys/{id}/places-ahead`).
    let placesAhead: any PlacesAheadSearching

    init(client: APIClient, database: LocalDatabase) {
        planner = RemoteRoutePlanner(client: client)
        savedPlans = RemoteSavedPlans(client: client)
        recentPlans = RemoteRecentPlans(client: client)
        journeys = RemoteJourneyRepository(client: client, database: database)
        navigationPlans = RemoteNavigationPlanStore(client: client, database: database)
        replanner = RemoteRoutePlanner(client: client)
        liveUpdates = RemoteJourneyLiveUpdates(client: client)
        placesAhead = RemotePlacesAhead(client: client)
    }
}

#if DEBUG
extension FixtureJourneyPlan {
    /// Plan sunucusunun özeti yolculuk fixture'ının biçimine; iki servis birbirini import etmez.
    nonisolated fileprivate init(summary: FixturePlanJourneySummary) {
        self.init(
            isFeasible: summary.isFeasible, originName: summary.originName, destinationName: summary.destinationName,
            distanceM: summary.distanceM, totalDurationS: summary.totalDurationS,
            chargeStopCount: summary.chargeStopCount)
    }
}

extension FixtureJourneyForecast {
    /// Plan sunucusunun tahmini yolculuk fixture'ının biçimine.
    nonisolated fileprivate init(plan: FixturePlanForecast) {
        self.init(
            currentSocFraction: plan.currentSocFraction, remainingDistanceM: plan.remainingDistanceM,
            remainingDurationS: plan.remainingDurationS,
            points: plan.points.map {
                Point(
                    stationID: $0.stationID, waypointIndex: $0.waypointIndex,
                    arrivalSocFraction: $0.arrivalSocFraction, eta: $0.eta)
            })
    }
}
#endif
