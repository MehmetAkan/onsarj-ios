import CoreLocation
import DesignSystem
import Foundation
import LocationKit
import MapEngine
import Observation
import OnsarjDomain

/// Ana harita ekranının durumu: kamera, konum izni ve kullanıcının konumu.
///
/// Konum izni ana harita ilk açıldığında izin açıklama ekranından istenir (`PermissionPrimerView`, CLAUDE.md
/// bölüm 7). İzin hâlâ sorulmamışsa (ör. "Bir kez izin ver"in süresi bitti) "konumuma dön" butonu da ister. İzin
/// verilmişse kamera açılışta kullanıcının konumuna gider.
/// Konum bilinmezken harita cihazın bölge ayarındaki ülkenin üzerinde açılır; bölge
/// belirlenemezse `CountryBounds.fallbackRegionCode` ülkesinde.
///
/// Haritadaki istasyonlar `StationFeed`'den gelir. Seçili istasyon ekranın dışında tutulur (`HomeMapView`'un
/// `selectedStation` bağı): detay sayfası kapanınca seçimi uygulama katmanı kaldırır.
@MainActor
@Observable
final class HomeMapModel {
    /// Alt sayfanın kademesi (`DetentSheet`, K-22, K-25).
    typealias SheetDetent = DesignSystem.SheetDetent

    let camera: MapCamera
    private(set) var authorization: LocationAuthorization
    private(set) var userLocation: CLLocation?

    /// Haritadaki istasyonlar.
    let stationFeed: StationFeed

    /// Alt sayfanın kademesi. Ekran orta kademede açılır.
    var sheetDetent: SheetDetent = .medium

    /// Haritada en son görünen bölgenin merkezi; harita henüz durmadıysa `nil`.
    @ObservationIgnored private var visibleCenter: GeoCoordinate?

    /// İzin reddedilmişken butona dokunulunca Ayarlar'a yönlendiren uyarı.
    var isLocationDeniedAlertPresented = false

    @ObservationIgnored private let locationSource: any LocationSource

    /// İzin penceresi butona dokunularak açıldıysa, izin verilince kamera konuma gider. İzin açıklama ekranından ilk
    /// kez verildiğinde de (`notDetermined` → `authorized`) gider; Ayarlar'dan sonradan açılan izin kamerayı oynatmaz.
    @ObservationIgnored private var followsUserWhenAuthorized = false

    init(
        locationSource: any LocationSource,
        stationRepository: any StationRepository,
        stationDebounce: Duration = StationFeed.defaultDebounce,
        locale: Locale = .current
    ) {
        self.locationSource = locationSource
        stationFeed = StationFeed(repository: stationRepository, debounce: stationDebounce)
        authorization = locationSource.authorization
        camera = MapCamera(initialRegion: CountryBounds.forRegion(of: locale).map(Self.region))
        if authorization == .authorized {
            camera.followUser()
        }
    }

    /// "Konumuma dön" butonu.
    func recenter() {
        switch authorization {
        case .authorized:
            camera.followUser()
        case .notDetermined:
            followsUserWhenAuthorized = true
            locationSource.requestAuthorization()
        case .denied:
            isLocationDeniedAlertPresented = true
        }
    }

    /// Kamera durdu; görünen bölge `visible`, yakınlaşma `zoom`. Bölgenin merkezi saklanır, istasyonlar istenir.
    func cameraDidIdle(_ visible: GeoBoundingBox, zoom: Double) {
        visibleCenter = GeoCoordinate(
            latitude: (visible.southWest.latitude + visible.northEast.latitude) / 2,
            longitude: (visible.southWest.longitude + visible.northEast.longitude) / 2)
        stationFeed.cameraDidIdle(visible, zoom: zoom)
    }

    /// Yakındaki istasyonların merkezi için konum bilgisi. Harita henüz hiç durmadıysa açılış bölgesinin merkezi;
    /// açılış bölgesi de yoksa harita dünyanın tamamıyla açılmıştır ve merkezi (0, 0) noktasıdır.
    var nearbyOrigin: NearbyStationsOrigin {
        let initialCenter = camera.initialRegion.map {
            GeoCoordinate(latitude: ($0.south + $0.north) / 2, longitude: ($0.west + $0.east) / 2)
        }
        return NearbyStationsOrigin(
            userLocation: userLocation.map {
                GeoCoordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
            },
            mapCenter: visibleCenter ?? initialCenter ?? GeoCoordinate(latitude: 0, longitude: 0)
        )
    }

    /// Dokunulan pinin istasyonu; haritada yoksa `nil`.
    func station(withID id: Station.ID) -> Station? {
        stationFeed.station(withID: id)
    }

    /// İzin değişikliklerini dinler. Ekran görünür kaldıkça çalışır.
    func observeAuthorization() async {
        for await authorization in locationSource.authorizationUpdates() {
            apply(authorization)
        }
    }

    /// Kullanıcının konumunu dinler. İzin yokken akış bekler, izin verilince başlar.
    func observeLocation() async {
        for await location in locationSource.locationUpdates() {
            userLocation = location
        }
    }

    private static func region(_ bounds: CountryBounds) -> MapCamera.Region {
        MapCamera.Region(west: bounds.west, south: bounds.south, east: bounds.east, north: bounds.north)
    }

    func apply(_ authorization: LocationAuthorization) {
        let isFirstGrant = self.authorization == .notDetermined && authorization == .authorized
        self.authorization = authorization
        switch authorization {
        case .authorized:
            if followsUserWhenAuthorized || isFirstGrant {
                followsUserWhenAuthorized = false
                camera.followUser()
            }
        case .denied:
            // İzin Ayarlar'dan geri alındıysa eski konum gösterilmeye devam etmez.
            followsUserWhenAuthorized = false
            userLocation = nil
        case .notDetermined:
            break
        }
    }
}
