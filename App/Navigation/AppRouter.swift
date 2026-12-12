import CoreGraphics
import MapEngine
import Observation
import OnsarjDomain
import RoutePlanningFeature
import StationDetailFeature

/// Özellikler arası tek geçiş noktası (CLAUDE.md 5.3 kural 1).
///
/// Özellik ekranları kendi geçişini yapmaz; kullanıcının isteğini kapanışlarla dışarı
/// bildirir. Bu istekler burada gezinme yığınına çevrilir.
@MainActor
@Observable
final class AppRouter {
    /// Uygulamanın hangi akışta olduğu. Her akışın kendi kök ekranı vardır.
    enum Flow: Equatable {
        /// Karşılama ekranıyla başlayan kayıt akışı.
        case signUp
        /// Ana harita.
        case home
    }

    /// Şu anki akış.
    private(set) var flow: Flow

    /// Kök ekranın üzerindeki ekranlar, alttan üste.
    var path: [Route] = []

    /// Arama sayfası ana haritanın üstünde büyük bir modal olarak açık mı (K-25).
    var isSearchPresented = false

    /// Plan seçenekleri (ve ondan açılan şarj ağları sayfaları) ana haritanın üstünde modal olarak açık mı.
    var isPlanOptionsPresented = false

    /// Ayarlar (menü düğmesi) ana haritanın üstünde modal olarak açık mı. Araç, şarj ağları ve plan seçenekleri
    /// sayfaları da bu modalın yığınında açılır.
    var isSettingsPresented = false

    /// Ayarları açık olan araç; `nil` ise araç ayarları modalı kapalı.
    var vehicleSettings: VehicleSettingsPresentation?

    /// "Araçlarınız" / "Araç ekle" modalı; `nil` ise kapalı.
    var garage: GaragePresentation?

    /// Haritada seçili istasyon (pin büyür, harita ortalar). Pine dokununca detay sayfası açılır; listeden bir
    /// istasyon açılınca liste açık kalır. İstasyon sayfası kapanınca `nil` olur.
    private(set) var selectedStation: Station?

    /// Haritanın üstündeki istasyon sayfası; `nil` ise kapalı. Detay ve liste aynı anda açık olamaz.
    private(set) var stationSheet: StationSheet?

    /// Yakındaki istasyonlar listesinin süzgeçleri; oturum boyunca bellekte kalır, kalıcı saklanmaz.
    var stationListFilters = StationListFilters()

    /// İstasyon sayfasının orta kademedeki üst kenarı (global); harita seçili pini bunun üstünde kalan alanın
    /// ortasına getirir. Sayfa kapanınca `nil`.
    var stationSheetTop: CGFloat?

    /// Haritadaki seçim değişti (pine veya boş haritaya dokunuldu). Liste açık değilse pin detay sayfasını açar,
    /// boş harita kapatır. Liste açıkken harita dokunmaya kapalıdır.
    func mapSelectionChanged(_ station: Station?) {
        if case .list = stationSheet { return }
        guard !isRouteOpen else { return }
        selectedStation = station
        stationSheet = station == nil ? nil : .detail
    }

    /// Listeden itilen detay değişti (karta dokunuldu veya geri dönüldü); harita o istasyonu seçer.
    func listSelectionChanged(_ station: Station?) {
        selectedStation = station
    }

    /// Şimşek düğmesi: yakındaki istasyonlar listesi. Haritadaki seçim kalkar.
    func openNearbyStations(from origin: StationListOrigin) {
        guard !isRouteOpen else { return }
        selectedStation = nil
        stationSheet = .list(origin)
    }

    /// İstasyon sayfası kapandı (X, aşağı çekme, boş harita); seçim kalkar.
    func closeStationSheet() {
        stationSheet = nil
        selectedStation = nil
        stationSheetTop = nil
    }

    // MARK: - Rota (Hedefler)

    /// Hedefler açıkken rota taslağı; `nil` ise Hedefler kapalı.
    var routeDraft: RouteDraft?

    /// Haritada önizlenen rota; Hedefler'den gelir, Hedefler kapanınca kalkar.
    var routePreview: MapRoutePreview?

    /// Hedefler'in aramadan istediği nokta; `nil` değilse arama seçim kipinde açıktır.
    var routePick: RoutePickTarget?

    /// Hedefler sayfasının üst kenarı (global); harita rotayı bunun üstüne sığdırır.
    var routeSheetTop: CGFloat?

    /// Kapanmakta olan sayfanın (arama, istasyon) ardından açılacak taslak. Aynı anda iki sayfa sunulamaz;
    /// Hedefler, önceki sayfa kapandığında (`presentPendingRoute`) açılır.
    private var pendingRouteDraft: RouteDraft?

    /// Hedefler açık mı veya açılmak üzere mi. Açıkken haritanın ve ana sayfanın diğer sayfaları açılmaz.
    var isRouteOpen: Bool {
        routeDraft != nil || pendingRouteDraft != nil
    }

    /// Ana sayfanın alt sayfası ve yüzen düğmeleri gizli mi: Hedefler veya istasyon sayfası (detay ya da yakındaki
    /// istasyonlar listesi) açıkken iki sayfa üst üste binmez; sayfa kapanınca geri gelir.
    var hidesHomeSheet: Bool {
        isRouteOpen || stationSheet != nil
    }

    /// Haritanın üstünde açık sayfanın üst kenarı: Hedefler veya istasyon sayfası.
    var presentedSheetTop: CGFloat? {
        if routeDraft != nil { return routeSheetTop }
        return stationSheet == nil ? nil : stationSheetTop
    }

    /// Arama sayfasında bir satır seçildi: arama kapanır, ardından Hedefler "Benim konumum → nokta" ile açılır.
    func searchSelected(_ point: RoutePoint) {
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: point)
        isSearchPresented = false
    }

    /// İstasyon sayfasında "Yol tarifi al": sayfa kapanır, ardından Hedefler "Benim konumum → istasyon" ile açılır.
    func directionsRequested(to id: Station.ID) {
        guard let station = selectedStation, station.id == id else { return }
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: RoutePoint(kind: .station(station)))
        closeStationSheet()
    }

    /// Önceki sayfa kapandı; bekleyen taslak varsa Hedefler açılır.
    func presentPendingRoute() {
        guard let pendingRouteDraft else { return }
        self.pendingRouteDraft = nil
        routeDraft = pendingRouteDraft
    }

    /// Arama seçim kipinde bir nokta seçildi: taslağa yazılır, arama kapanır.
    func pickSelected(_ point: RoutePoint) {
        if let routePick, var draft = routeDraft {
            routePick.apply(point, to: &draft)
            routeDraft = draft
        }
        routePick = nil
    }

    /// Hedefler kapandıktan sonra açılacak garaj modalı. Aynı anda iki sayfa sunulamaz; garaj, Hedefler kapandığında
    /// (`presentPendingGarage`) açılır.
    private var pendingGarage: GaragePresentation?

    /// Plan sonucunda araç olmadığı için "Araç ekle"ye dokunuldu: Hedefler kapanır, ardından "Araç ekle" açılır.
    func addVehicleFromRoute() {
        pendingGarage = .addVehicle
        closeRoute()
    }

    /// Hedefler kapandı; bekleyen garaj modalı varsa açılır.
    func presentPendingGarage() {
        guard let pendingGarage else { return }
        self.pendingGarage = nil
        garage = pendingGarage
    }

    /// Hedefler kapandı (geri, aşağı çekme): taslak ve haritadaki rota kalkar; kameraya dokunulmaz.
    func closeRoute() {
        routeDraft = nil
        routePreview = nil
        routePick = nil
        routeSheetTop = nil
    }

    /// Araç verisinin sürümü. Araç ayarları veya garaj modalı kapanınca artar; ana sayfadaki kart aracı
    /// yeniden yükler.
    private(set) var vehicleRevision = 0

    /// Araçları değiştirebilen bir modal kapandı (X, aşağı çekme, araç seçildi, eklendi veya silindi).
    func vehiclesDidChange() {
        vehicleRevision += 1
    }

    /// Çıkış yapıldı veya hesap silindi. Giriş akışı henüz yok: Ayarlar kapanır ve ana sayfaya dönülür.
    func didSignOut() {
        isSettingsPresented = false
    }

    /// - Parameter flow: Açılıştaki akış.
    init(flow: Flow = .signUp) {
        self.flow = flow
    }

    /// Kayıt akışını bitirir ve ana haritaya geçer.
    ///
    /// Kayıt ekranları yığından tamamen çıkarılır; ana haritadan geri dönerek kayıt
    /// akışına ulaşılamaz.
    func completeSignUp() {
        path.removeAll()
        flow = .home
    }

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// En üstteki ekranı `route` ile değiştirir; geri dönüldüğünde değiştirilen ekrana
    /// değil, onun altındakine gidilir. Yığın boşsa `route` eklenir.
    ///
    /// Bir daha açılmaması gereken ekranlar için kullanılır (ör. harcanmış SMS kodu ekranı).
    func replaceTop(with route: Route) {
        if !path.isEmpty {
            path.removeLast()
        }
        path.append(route)
    }
}

/// Araç ayarları modalının sunumu: hangi aracın ayarları açık.
struct VehicleSettingsPresentation: Identifiable, Equatable {
    let vehicleID: Vehicle.ID

    var id: String { vehicleID.rawValue }
}

/// Haritanın üstündeki istasyon sayfası.
enum StationSheet: Equatable {
    /// Pinden açılan detay; istasyon `selectedStation`.
    case detail
    /// Şimşekten açılan yakındaki istasyonlar listesi; detaylar listenin içinde itilir.
    case list(StationListOrigin)
}

/// "Araçlarınız" / "Araç ekle" modalının sunumu: hangi sayfayla açıldığı.
enum GaragePresentation: String, Identifiable {
    /// Kartın adı ve okundan: araç listesi.
    case vehicles
    /// Araç yokken kartın "Araç ekle"sinden: markalar.
    case addVehicle

    var id: String { rawValue }
}
