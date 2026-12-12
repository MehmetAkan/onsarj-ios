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
    /// Backend bağlantısı: oturum ve açılış yapılandırması. Açılışta `startBackend()` ile bir kez başlar.
    let backend = BackendDependencies.make()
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

    /// Kullanıcının araçları. Backend hazır olana kadar Debug'da fixture (K-23); Release'de boş
    /// depo: uydurma veri dağıtıma girmez. İlk TestFlight dağıtımından önce gerçek depo gelir.
    /// Debug'da kartın hali başlatma argümanıyla seçilir: `-onsarjFixtureScenario <değer>`
    /// (`default`, `noImage`, `noVehicles`, `failure`).
    private(set) lazy var vehicleRepository: any VehicleRepository = makeVehicleRepository()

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

    /// Şarj ağı kataloğu. Backend hazır olana kadar Debug'da fixture (K-23); Release'de boş liste:
    /// uydurma veri dağıtıma girmez.
    private(set) lazy var chargingNetworkCatalog: any ChargingNetworkCatalog = Self.makeChargingNetworkCatalog()

    private static func makeChargingNetworkCatalog() -> any ChargingNetworkCatalog {
        #if DEBUG
        return FixtureChargingNetworkCatalog()
        #else
        return NoChargingNetworksCatalog()
        #endif
    }

    /// Eklenebilecek araçların kataloğu. Debug'da fixture (K-23, K-26), Release'de boş: uydurma veri
    /// dağıtıma girmez.
    private(set) lazy var vehicleCatalog: any VehicleCatalog = Self.makeVehicleCatalog()

    private static func makeVehicleCatalog() -> any VehicleCatalog {
        #if DEBUG
        return FixtureVehicleCatalog()
        #else
        return EmptyVehicleCatalog()
        #endif
    }

    /// Haritadaki şarj istasyonları. Debug'da fixture (K-23, K-26), Release'de boş liste: uydurma veri
    /// dağıtıma girmez. Debug'da yoğunluk başlatma argümanıyla seçilir: `-onsarjStationScenario dense`
    /// (1000 istasyon); varsayılan elle yazılmış liste.
    private(set) lazy var stationRepository: any StationRepository = makeStationRepository()

    #if DEBUG
    /// Fixture görselleri (araç görseli, ağ logoları); ilk ihtiyaçta bir kez yazılır.
    private lazy var fixtureImages = FixtureImageExporter.exportImages()
    #endif

    private func makeStationRepository() -> any StationRepository {
        #if DEBUG
        let value = UserDefaults.standard.string(forKey: FixtureStationScenario.userDefaultsKey)
        let images = fixtureImages
        return FixtureStationRepository(scenario: FixtureStationScenario(value: value)) { images[$0] }
        #else
        return NoStationsRepository()
        #endif
    }

    private func makeVehicleRepository() -> any VehicleRepository {
        #if DEBUG
        let scenario = FixtureScenario(value: UserDefaults.standard.string(forKey: FixtureScenario.userDefaultsKey))
        let images = fixtureImages
        return FixtureVehicleRepository(scenario: scenario) { images[$0] }
        #else
        return NoVehiclesRepository()
        #endif
    }
}

#if !DEBUG
/// Release'de, backend bağlanana kadar araç listesi boştur; kart "Araç ekle" halinde açılır. Liste boş
/// olduğu için yazma işlemlerinin hedefi de yoktur.
private struct NoVehiclesRepository: VehicleRepository {
    func vehicles() async throws -> [Vehicle] { [] }

    func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func deleteVehicle(_ id: Vehicle.ID) async throws {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    /// Katalog Release'de boş olduğu için eklenecek varyant da yoktur.
    func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.variantNotFound
    }

    func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }
}

/// Release'de, backend bağlanana kadar haritada ve yakındakiler listesinde istasyon yoktur.
private struct NoStationsRepository: StationRepository {
    func stations(in box: GeoBoundingBox) async throws -> [Station] { [] }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        throw StationRepositoryError.stationNotFound
    }

    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }

    func searchStations(matching query: String, limit: Int) async throws -> [Station] { [] }
}

/// Release'de, backend bağlanana kadar araç kataloğu boştur.
private struct EmptyVehicleCatalog: VehicleCatalog {
    func brands() async throws -> [VehicleBrand] { [] }
    func models(of brandID: VehicleBrand.ID) async throws -> [VehicleModel] { [] }
    func variants(of modelID: VehicleModel.ID) async throws -> [VehicleVariant] { [] }
}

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

/// Release'de, backend bağlanana kadar şarj ağı kataloğu boştur; seçici "Sonuç bulunamadı" gösterir.
private struct NoChargingNetworksCatalog: ChargingNetworkCatalog {
    func networks(matching query: String) async throws -> [ChargingNetwork] { [] }
    func networks(withIDs ids: [ChargingNetwork.ID]) async throws -> [ChargingNetwork] { [] }
}
#endif
