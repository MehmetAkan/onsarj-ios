import CoreLocation
import MapEngine
import NavigationEngine
import Observation
import OnsarjDomain

/// Gösterge panelindeki (CarPlay Dashboard) küçük haritanın durumu.
///
/// Küçük harita bir bakışta okunur ve dokunulmaz: navigasyon sürerken navigasyon haritası (rota, konum göstergesi,
/// takip kamerası), navigasyon yokken kullanıcının konumu. İstasyon katmanı çizilmez; küçük alanda okunmaz ve
/// telefon, araç ekranı ve panel aynı anda harita çizerken yükü azaltır. Sıradaki dönüşü panelde Apple çizer
/// (navigasyon oturumunun manevrası, `CarPlayGuidance`).
///
/// Araç ekranının haritasından (`CarPlayMapModel`) bağımsızdır; aynı tek navigasyon oturumunu dinler (CLAUDE.md 5.3
/// kural 5) ama kendi kameralarını taşır.
@MainActor
@Observable
public final class CarPlayDashboardMapModel {
    public let camera: MapCamera
    public private(set) var userLocation: CLLocation?
    /// Uygulamanın tek navigasyon oturumu; panel yalnızca dinler.
    public let navigation: NavigationSession
    /// Paneldeki navigasyon haritasının kamerası; araç ekranındakinden bağımsızdır.
    public let navigationCamera = NavigationCameraControl()

    /// Navigasyon sürüyor mu (rota hesaplanırken, yönlendirmede, durakta).
    public var isNavigating: Bool { navigation.request != nil }

    @ObservationIgnored private let locationUpdates: () -> AsyncStream<CLLocation>

    /// - Parameters:
    ///   - navigation: Uygulamanın tek navigasyon oturumu.
    ///   - locationUpdates: Kullanıcının konum akışı; izin yokken bekler.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge; `nil` ise dünya.
    public init(
        navigation: NavigationSession,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?
    ) {
        self.navigation = navigation
        self.locationUpdates = locationUpdates
        camera = MapCamera(initialRegion: initialRegion.map(MapCamera.Region.init))
    }

    /// Konum akışını dinler; harita göründüğü sürece çalışır. İlk konum gelince kamera kullanıcıyı izler.
    func observeLocation() async {
        for await location in locationUpdates() {
            if userLocation == nil { camera.followUser() }
            userLocation = location
        }
    }
}

extension MapCamera.Region {
    /// Domain'deki sınır kutusundan kamera bölgesi.
    init(_ box: GeoBoundingBox) {
        self.init(
            west: box.southWest.longitude, south: box.southWest.latitude,
            east: box.northEast.longitude, north: box.northEast.latitude)
    }
}
