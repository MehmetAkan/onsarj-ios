import AuthFeature
import AuthService
import Foundation
import LocationKit
import MapEngine
import NavigationEngine
import OnsarjDomain
import PhoneNumbers
import PlaceService
import PushNotifications
import RoutePlanningService
import SearchFeature
import StationDetailFeature
import StationService
import VehicleService

/// Uygulama boyunca paylaşılan bağımlılıklar (CLAUDE.md 5.3 kural 2 ve 7).
///
/// Somut nesneler yalnızca burada oluşturulur ve ekranlara `init` ile verilir.
@MainActor
final class AppDependencies {
    /// Uygulamanın tek bağımlılık kökü. Telefon sahnesi (SwiftUI) ve CarPlay sahnesi aynı örneği kullanır: CarPlay
    /// sahnesinin temsilcisini UIKit sınıf adından kurar, ona `init` ile bağımlılık verilemez (CLAUDE.md 5.3 kural
    /// 7'nin tek istisnası; yalnızca `App/` hedefinden görünür).
    static let shared = AppDependencies()

    /// Backend bağlantısı: oturum, açılış yapılandırması ve garaj. Açılışta `startBackend()` ile bir kez başlar.
    private(set) lazy var backend = makeBackend()
    private var backendStart: Task<Void, Never>?

    /// Oturumu (saklı ya da yeni misafir) ve açılış yapılandırmasını hazırlar. Yalnızca ilk çağrı başlatır; sonraki
    /// çağrılar hazırlığın bitmesini bekler (ör. açılışta yarım kalan yolculuk aranmadan önce). Misafir oturumu
    /// açılamazsa bu açılışta yeniden denenmez.
    func startBackend() async {
        if backendStart == nil {
            backendStart = Task { [self] in
                await backend.start()
                await authGate.refresh()
                #if DEBUG
                await FixtureJourneySeed.runIfRequested(dependencies: self)
                await FixtureSavedPlacesSeed.runIfRequested(dependencies: self)
                #endif
            }
        }
        await backendStart?.value
    }

    /// Telefon numarası kuralları. Metadata yüklemesi pahalıdır; tek örnek paylaşılır ve
    /// ilk ihtiyaçta oluşturulur, böylece açılış süresine eklenmez.
    private(set) lazy var phoneNumberFormatter = PhoneNumberFormatter()

    /// Cihazın konumu ve konum izni. Tek örnek: harita ve ileride navigasyon aynı akışı dinler.
    private(set) lazy var locationSource: any LocationSource = DeviceLocationSource()

    /// Bildirim izni. Yalnızca izin istenir; APNs kaydı ayrı iştir (K-09).
    private(set) lazy var notificationPermission: any NotificationPermission = SystemNotificationPermission()

    /// Konum bilinmezken haritaların açıldığı bölge: cihazın bölge ayarındaki ülke (araç ekranı).
    var initialMapRegion: GeoBoundingBox? {
        CountryBounds.forRegion()
            .map {
                GeoBoundingBox(
                    southWest: GeoCoordinate(latitude: $0.south, longitude: $0.west),
                    northEast: GeoCoordinate(latitude: $0.north, longitude: $0.east))
            }
    }

    /// Kullanıcının araçları (`/me/vehicles`). Debug ve Release'de backend; `-onsarjBackend fixture` kipinde
    /// sahte backend (`BackendDependencies`).
    var vehicleRepository: any VehicleRepository {
        backend.vehicleRepository
    }

    /// Açılış yapılandırması (K-14); garaj ve profil sınırları buradan okunur.
    var appConfig: any AppConfigProviding {
        backend.appConfig
    }

    /// Kayıtlı kullanıcının hesabı (`GET`/`PATCH`/`DELETE /me`, çıkış).
    var accountRepository: any AccountRepository {
        backend.accountRepository
    }

    /// Rıza kayıtları (`/me/consents`): kayıttaki onay, "Şartlar güncellendi" ve pazarlama izni.
    var consentRepository: any ConsentRepository {
        backend.consentRepository
    }

    /// Rıza ekranlarının kaynakları: kayıttaki onay ve "Şartlar güncellendi".
    var consentServices: ConsentServices {
        ConsentServices(appConfig: backend.appConfig, repository: backend.consentRepository)
    }

    /// Kayıt/giriş kapısı (K-30): Plan ve `403 registration_required` modalı buradan açar; misafirin ana haritadaki
    /// aksiyonları `access`'e bakılarak küçük modala döner. İlk durum Keychain'deki oturumdan gelir (ağ beklenmez).
    private(set) lazy var authGate = AuthGate(initialAccess: backend.launchAccess) { [backend] in
        await backend.accountAccess()
    }

    /// Yer araması (K-29 ek notu): backend üzerinden; `-onsarjBackend fixture` kipinde sahte backend
    /// (`BackendDependencies`).
    var placeSearch: any PlaceSearching {
        backend.placeSearch
    }

    /// Ana sayfadaki kategori çiplerinin listesi: çevredeki belirli türdeki yerler.
    var placeCategories: any PlaceCategorySearching {
        backend.placeCategories
    }

    /// Kayıtlı yerler (`/me/saved-places`).
    var savedPlaces: any SavedPlaces {
        backend.savedPlaces
    }

    /// Arama geçmişi ("Son arananlar"): yerler ve istasyonlar; cihazda, en çok 20 kayıt (K-29 ek notu). Fixture
    /// kipinde `-onsarjResetSearchHistory YES` açılışta geçmişi siler (geçmişi sınayan UI testinin ilk açılışı).
    private(set) lazy var searchHistoryStore: any SearchHistoryStoring = {
        let store = UserDefaultsSearchHistoryStore()
        #if DEBUG
        if BackendDependencies.isFixtureRequested, UserDefaults.standard.bool(forKey: "onsarjResetSearchHistory") {
            store.clear()
        }
        #endif
        return store
    }()

    /// Arama sayfasının kaynakları: yer araması, istasyonlar, geçmiş ve konum.
    func searchSources() -> SearchSources {
        SearchSources(
            places: placeSearch, stations: stationRepository, history: searchHistoryStore, savedPlaces: savedPlaces,
            locationUpdates: { [locationSource] in locationSource.locationUpdates() })
    }

    /// Haritada dokunulan yerin ayrıntısı (`GET /places/details`).
    var placeDetails: any PlaceDetailsProviding {
        backend.placeDetails
    }

    /// Mapbox genel (`pk.`) erişim belirteci; Info.plist'teki `MBXAccessToken`. Yoksa boş: istekler atılmaz.
    private static var mapboxAccessToken: String {
        Bundle.main.object(forInfoDictionaryKey: "MBXAccessToken") as? String ?? ""
    }

    /// Araç kartındaki batarya yüzdesi; cihazda saklanır.
    private(set) lazy var batteryLevelStore: any BatteryLevelStoring = UserDefaultsBatteryLevelStore()

    /// Kullanıcının rota planlama tercihleri: backend'de (`/me/route-preferences`), kalıcı kaçınılan istasyonlar
    /// cihazda. `-onsarjBackend fixture` kipinde sahte backend (`BackendDependencies`).
    var routePreferencesStore: any RoutePreferencesStoring {
        backend.routePreferencesStore
    }

    /// Hedefler'deki ön rota (tahmini rota): Debug'da ve Release'de Mapbox Directions (K-28), erişim belirteci
    /// Info.plist'teki `MBXAccessToken`'dan (genel `pk.` belirteci). Debug'da başlatma argümanıyla fixture seçilir:
    /// `-onsarjRouteEstimator fixture` (UI testleri internete bağlı kalmasın diye). Alınamazsa Hedefler çizgisiz
    /// çalışır, Plan düğmesi etkilenmez.
    private(set) lazy var routeEstimator: any RouteEstimating = Self.makeRouteEstimator()

    /// `-onsarjRouteEstimator` argümanının `UserDefaults` anahtarı ve fixture değeri.
    private static let routeEstimatorKey = "onsarjRouteEstimator"
    private static let fixtureRouteEstimatorValue = "fixture"

    private static func makeRouteEstimator() -> any RouteEstimating {
        #if DEBUG
        if UserDefaults.standard.string(forKey: routeEstimatorKey) == fixtureRouteEstimatorValue {
            return FixtureRouteEstimator()
        }
        #endif
        return MapboxRouteEstimator(accessToken: mapboxAccessToken)
    }

    /// Şarj duraklı plan (R2) ve kayıtlı planlar (API-7b): backend; `-onsarjBackend fixture` kipinde bellekteki plan
    /// sunucusu (`BackendDependencies.planning`).
    private lazy var planning = backend.planning(vehicles: vehicleRepository, estimator: routeEstimator)

    var routePlanner: any RoutePlanning {
        planning.planner
    }

    var savedPlans: any SavedPlans {
        planning.savedPlans
    }

    /// Son planlar (`/me/recent-plans`); plan servisleriyle aynı backend kipinde.
    var recentPlans: any RecentPlans {
        planning.recentPlans
    }

    /// Yolculuk kaydı (`/journeys`); plan servisleriyle aynı backend kipinde.
    var journeys: any JourneyRepository {
        planning.journeys
    }

    /// Rotada yer araması (`/journeys/{id}/places-ahead`); yolculuklarla aynı backend kipinde.
    var placesAhead: any PlacesAheadSearching {
        planning.placesAhead
    }

    /// Navigasyondaki planın cihazdaki kopyası; yarım kalan yolculuk açılışta bununla sürer (CLAUDE.md 5.5).
    var navigationPlans: any NavigationPlanStore {
        planning.navigationPlans
    }

    /// Yolda yeniden plan (`/journeys/{id}/replans`); plan servisleriyle aynı backend kipinde.
    var replanner: any JourneyReplanning {
        planning.replanner
    }

    /// Şarj sonucu ("Cihaz sorunsuz çalıştı mı?", `/stations/{id}/charge-feedback`).
    var chargeFeedback: any ChargeFeedbackSending {
        backend.chargeFeedback
    }

    /// Navigasyon sürerken yolculuğun canlı hali; plan servisleriyle aynı backend kipinde.
    var journeyLiveUpdates: any JourneyLiveUpdating {
        planning.liveUpdates
    }

    /// Navigasyon ekranının ve yolculuğun yöneticisi. Telefon sahnesi ve CarPlay sahnesi aynı örneği kullanır: araçta
    /// "Bitir" telefondaki yolculuğu da bitirir.
    private(set) lazy var drive = DriveCoordinator()

    /// Uygulamanın tek navigasyon oturumu (CLAUDE.md 5.3 kural 5); telefon ekranı ve CarPlay bunu dinler.
    /// Debug'da `-onsarjNavigation simulated` konumu rota boyunca kendisi ilerletir (UI testleri ve masa başı deneme).
    private(set) lazy var navigationSession = NavigationSession(mode: Self.navigationMode)

    /// `-onsarjNavigation` argümanının `UserDefaults` anahtarı ve simülasyon değeri.
    private static let navigationKey = "onsarjNavigation"
    private static let simulatedNavigationValue = "simulated"

    /// Navigasyon cihazın konumuyla mı ilerler; simülasyonda konum izni gerekmez.
    var navigationUsesDeviceLocation: Bool {
        Self.navigationMode == .live
    }

    private static var navigationMode: NavigationSession.LocationMode {
        #if DEBUG
        if UserDefaults.standard.string(forKey: navigationKey) == simulatedNavigationValue { return .simulated }
        #endif
        return .live
    }

    /// Şarj ağı kataloğu (`/charging-networks`); backend kipi `vehicleRepository` ile aynıdır.
    var chargingNetworkCatalog: any ChargingNetworkCatalog {
        backend.chargingNetworkCatalog
    }

    /// Eklenebilecek araçların kataloğu (`/vehicle-catalog`); backend kipi `vehicleRepository` ile aynıdır.
    var vehicleCatalog: any VehicleCatalog {
        backend.vehicleCatalog
    }

    /// Şarj istasyonları: harita, yakındakiler ve detay (`/stations`); backend kipi `vehicleRepository` ile aynıdır.
    var stationRepository: any StationRepository {
        backend.stationRepository
    }

    /// İstasyon detayı, liste, favoriler ve oylar; oy vermeden önce hesap istenir (K-30).
    private(set) lazy var stationDetailSources = StationDetailSources(
        stations: backend.stationRepository,
        favorites: backend.favoriteStations,
        ratings: backend.stationRating,
        authorizeRating: { [authGate] in await authGate.authorize(.rating) },
        history: searchHistoryStore
    )

    #if DEBUG
    /// Fixture görselleri (araç görseli, ağ logoları); fixture backend kurulurken bir kez yazılır.
    private lazy var fixtureImages = FixtureImageExporter.exportImages()
    #endif

    private func makeBackend() -> BackendDependencies {
        #if DEBUG
        BackendDependencies.make { self.fixtureImages }
        #else
        BackendDependencies.make { [:] }
        #endif
    }
}
