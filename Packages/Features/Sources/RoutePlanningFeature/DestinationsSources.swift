import CoreLocation
import MapEngine
import OnsarjDomain

/// Hedefler modalının veri kaynakları: ön rota, plan, etkin araç, batarya yüzdesi, konum, plan seçenekleri ve
/// şarj ağı kataloğu. Somut uygulamalar uygulama katmanında bağlanır (CLAUDE.md 5.3 kural 2).
public struct DestinationsSources {
    let estimator: any RouteEstimating
    let planner: any RoutePlanning
    let vehicleRepository: any VehicleRepository
    let batteryStore: any BatteryLevelStoring
    let locationUpdates: @MainActor () -> AsyncStream<CLLocation>
    let preferencesStore: any RoutePreferencesStoring
    let networkCatalog: any ChargingNetworkCatalog
    let stationRepository: any StationRepository

    /// - Parameters:
    ///   - estimator: Ön rotanın (tahmini rota) kaynağı.
    ///   - planner: Şarj duraklı planın kaynağı.
    ///   - vehicleRepository: Etkin araç ve sürüş profili.
    ///   - batteryStore: Ana sayfadaki araç kartının batarya yüzdesi; planın başlangıç yüzdesi.
    ///   - locationUpdates: Kullanıcının konum akışı; "Benim konumum" bununla çözülür.
    ///   - preferencesStore: Plan seçeneklerinin deposu.
    ///   - networkCatalog: Şarj ağı kataloğu.
    ///   - stationRepository: Kalıcı kaçınılan istasyonların adları.
    public init(
        estimator: any RouteEstimating,
        planner: any RoutePlanning,
        vehicleRepository: any VehicleRepository,
        batteryStore: any BatteryLevelStoring,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>,
        preferencesStore: any RoutePreferencesStoring,
        networkCatalog: any ChargingNetworkCatalog,
        stationRepository: any StationRepository
    ) {
        self.estimator = estimator
        self.planner = planner
        self.vehicleRepository = vehicleRepository
        self.batteryStore = batteryStore
        self.locationUpdates = locationUpdates
        self.preferencesStore = preferencesStore
        self.networkCatalog = networkCatalog
        self.stationRepository = stationRepository
    }
}

/// Hedefler modalının dışarı bildirdiği istekler (CLAUDE.md 5.3 kural 1).
public struct DestinationsActions {
    let onBack: () -> Void
    let onPick: (RoutePickTarget) -> Void
    let onAddVehicle: () -> Void
    let onStartDriving: (RoutePlan) -> Void
    let onPreviewChange: (MapRoutePreview?) -> Void
    let authorizePlan: @MainActor () async -> Bool

    /// - Parameters:
    ///   - onBack: Hedefler'in geri okuna dokunuldu; Hedefler kapanmalı ve taslak bırakılmalı.
    ///   - onPick: Yeni bir nokta istendi ("Durak ekle" veya bir satıra dokunuldu).
    ///   - onAddVehicle: Araç olmadığı için plan istenemedi, "Araç ekle"ye dokunuldu.
    ///   - onStartDriving: Plan sonucunda "Sürüş"e dokunuldu; seçili alternatif verilir.
    ///   - onPreviewChange: Haritada önizlenecek rota (tahmini rota veya plan) değişti.
    ///   - authorizePlan: "Plan"a dokunuldu; plan başlatılabilir mi (K-30). Misafirde kayıt/giriş modalı açılır ve
    ///     sonucu beklenir; `false` ise plan başlatılmaz, istek gönderilmez ve Hedefler'de kalınır.
    public init(
        onBack: @escaping () -> Void,
        onPick: @escaping (RoutePickTarget) -> Void,
        onAddVehicle: @escaping () -> Void,
        onStartDriving: @escaping (RoutePlan) -> Void,
        onPreviewChange: @escaping (MapRoutePreview?) -> Void,
        authorizePlan: @escaping @MainActor () async -> Bool
    ) {
        self.onBack = onBack
        self.onPick = onPick
        self.onAddVehicle = onAddVehicle
        self.onStartDriving = onStartDriving
        self.onPreviewChange = onPreviewChange
        self.authorizePlan = authorizePlan
    }
}
