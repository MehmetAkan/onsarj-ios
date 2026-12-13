import AuthFeature
import AuthService
import Foundation
import LocationKit
import MapEngine
import OnsarjDomain
import PhoneNumbers
import PlaceService
import RoutePlanningService
import SearchEngine
import SearchFeature
import StationService
import VehicleService

/// Uygulama boyunca paylaşılan bağımlılıklar (CLAUDE.md 5.3 kural 2 ve 7).
///
/// Somut nesneler yalnızca burada oluşturulur ve ekranlara `init` ile verilir.
@MainActor
final class AppDependencies {
    /// Backend bağlantısı: oturum, açılış yapılandırması ve garaj. Açılışta `startBackend()` ile bir kez başlar.
    private(set) lazy var backend = makeBackend()
    private var didStartBackend = false

    /// Oturumu (saklı ya da yeni misafir) ve açılış yapılandırmasını hazırlar. Yalnızca ilk çağrı çalışır; misafir
    /// oturumu açılamazsa bu açılışta yeniden denenmez.
    func startBackend() async {
        guard !didStartBackend else { return }
        didStartBackend = true
        await backend.start()
        await authGate.refresh()
    }

    /// Telefon numarası kuralları. Metadata yüklemesi pahalıdır; tek örnek paylaşılır ve
    /// ilk ihtiyaçta oluşturulur, böylece açılış süresine eklenmez.
    private(set) lazy var phoneNumberFormatter = PhoneNumberFormatter()

    /// Cihazın konumu ve konum izni. Tek örnek: harita ve ileride navigasyon aynı akışı dinler.
    private(set) lazy var locationSource: any LocationSource = DeviceLocationSource()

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

    /// Kayıt/giriş modalının tek kapısı (K-30): Plan, `403 registration_required` ve Ayarlar buradan açar.
    private(set) lazy var authGate = AuthGate { [backend] in await backend.accountAccess() }

    /// Yer araması (K-29): Debug'da ve Release'de Mapbox Search Box, erişim belirteci Info.plist'teki
    /// `MBXAccessToken`'dan. Debug'da başlatma argümanıyla fixture seçilir: `-onsarjPlaceSearch fixture` (UI testleri
    /// internete bağlı kalmasın diye). Tek örnek: aynı anda tek arama sayfası açıktır, oturum belirteci paylaşılmaz.
    private(set) lazy var placeSearch: any PlaceSearching = Self.makePlaceSearch()

    /// `-onsarjPlaceSearch` argümanının `UserDefaults` anahtarı ve fixture değeri.
    private static let placeSearchKey = "onsarjPlaceSearch"
    private static let fixturePlaceSearchValue = "fixture"

    private static func makePlaceSearch() -> any PlaceSearching {
        #if DEBUG
        if UserDefaults.standard.string(forKey: placeSearchKey) == fixturePlaceSearchValue {
            return FixturePlaceSearch()
        }
        #endif
        return MapboxPlaceSearch(accessToken: mapboxAccessToken)
    }

    /// Arama geçmişi; cihazda, yalnızca istasyonlar (K-29).
    private(set) lazy var searchHistoryStore: any SearchHistoryStoring = UserDefaultsSearchHistoryStore()

    /// Arama sayfasının kaynakları: yer araması, istasyonlar, geçmiş ve konum.
    func searchSources() -> SearchSources {
        SearchSources(
            places: placeSearch, stations: stationRepository, history: searchHistoryStore,
            locationUpdates: { [locationSource] in locationSource.locationUpdates() })
    }

    /// Mapbox genel (`pk.`) erişim belirteci; Info.plist'teki `MBXAccessToken`. Yoksa boş: istekler atılmaz.
    private static var mapboxAccessToken: String {
        Bundle.main.object(forInfoDictionaryKey: "MBXAccessToken") as? String ?? ""
    }

    /// Araç kartındaki batarya yüzdesi; cihazda saklanır.
    private(set) lazy var batteryLevelStore: any BatteryLevelStoring = UserDefaultsBatteryLevelStore()

    /// Kullanıcının rota planlama tercihleri; cihazda saklanır. İleride backend'e taşınır. Debug'da
    /// `-onsarjResetRoutePreferences YES` açılışta kaydı siler (kalıcılığı sınayan UI testinin ilk açılışı; simülatörün
    /// verisine elle dokunulmaz).
    private(set) lazy var routePreferencesStore: any RoutePreferencesStoring = Self.makeRoutePreferencesStore()

    private static func makeRoutePreferencesStore() -> any RoutePreferencesStoring {
        let store = UserDefaultsRoutePreferencesStore()
        #if DEBUG
        if UserDefaults.standard.bool(forKey: resetRoutePreferencesKey) {
            store.reset()
        }
        #endif
        return store
    }

    #if DEBUG
    /// `-onsarjResetRoutePreferences` argümanının `UserDefaults` anahtarı.
    private static let resetRoutePreferencesKey = "onsarjResetRoutePreferences"
    #endif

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

    /// Şarj duraklı plan (R2). Debug'da fixture (K-23, K-26): istekler bellekteki bir backend gibi yanıtlanır, araç
    /// ve profil araç deposundan okunur. Senaryo başlatma argümanıyla seçilir: `-onsarjRouteScenario unreachable`
    /// (her istek "ulaşılamıyor"); varsayılan hesaplanan plan. Release'de hata: backend bağlanana kadar uydurma plan
    /// dağıtıma girmez; plan sonucu "Rota planlanamadı" gösterir.
    private(set) lazy var routePlanner: any RoutePlanning = makeRoutePlanner()

    private func makeRoutePlanner() -> any RoutePlanning {
        #if DEBUG
        let value = UserDefaults.standard.string(forKey: FixtureRoutePlanScenario.userDefaultsKey)
        let scenario = FixtureRoutePlanScenario(value: value)
        return FixtureRoutePlanner(vehicleRepository: vehicleRepository, estimator: routeEstimator, scenario: scenario)
        #else
        return UnavailableRoutePlanner()
        #endif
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

#if !DEBUG
/// Release'de, backend bağlanana kadar plan ve durak alternatifleri yoktur.
private struct UnavailableRoutePlanner: RoutePlanning {
    func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
        throw RoutePlanError.unavailable
    }

    func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative] {
        throw RoutePlanError.unavailable
    }
}
#endif
