import CarPlay
import CoreLocation
import MapEngine
import Observation
import OnsarjDomain

/// Araç ekranındaki haritanın durumu: kamera, kullanıcının konumu ve istasyonlar.
///
/// Telefon ekranının haritasından bağımsızdır; ikisi aynı istasyon deposunu ve konum kaynağını paylaşır ama kendi
/// kameralarını taşır. Harita `initialRegion` ile açılır; ilk konum gelince kullanıcıyı izlemeye başlar.
/// Konum izni araçta istenmez: izin yoksa konum akışı bekler ve harita açılış bölgesinde kalır.
@MainActor
@Observable
public final class CarPlayMapModel {
    public let camera: MapCamera
    public let stationFeed: StationFeed
    public private(set) var userLocation: CLLocation?

    @ObservationIgnored private let locationUpdates: () -> AsyncStream<CLLocation>
    /// İki parmakla yakınlaştırmada bir önceki ölçek; hareket ölçeği başlangıca göre verir.
    @ObservationIgnored private var lastZoomScale: Double = 1
    /// Sürükleme hareketinde bir önceki toplam kayma; hareket kaymayı başlangıca göre verir.
    @ObservationIgnored private var lastPanTranslation: CGPoint = .zero

    /// - Parameters:
    ///   - stationRepository: İstasyonların kaynağı (telefondaki haritayla aynı depo).
    ///   - locationUpdates: Kullanıcının konum akışı; izin yokken bekler.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge; `nil` ise dünya.
    public init(
        stationRepository: any StationRepository,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?
    ) {
        self.locationUpdates = locationUpdates
        stationFeed = StationFeed(repository: stationRepository)
        camera = MapCamera(
            initialRegion: initialRegion.map {
                MapCamera.Region(
                    west: $0.southWest.longitude, south: $0.southWest.latitude,
                    east: $0.northEast.longitude, north: $0.northEast.latitude)
            })
    }

    /// Konum akışını dinler; harita göründüğü sürece çalışır.
    func observeLocation() async {
        for await location in locationUpdates() {
            // İlk konum gelince kamera kullanıcıya gider; öncesinde açılış bölgesi görünür.
            if userLocation == nil { camera.followUser() }
            userLocation = location
        }
    }

    public func zoomIn() {
        camera.zoomIn()
    }

    public func zoomOut() {
        camera.zoomOut()
    }

    /// Konumuma dön.
    public func recenter() {
        camera.followUser()
    }

    /// Kaydırma kipindeki yön düğmeleri (aracın düğmesi, çevirmeli kumandası veya dokunmatik okları).
    public func pan(_ direction: CPMapTemplate.PanDirection) {
        if direction.contains(.up) { camera.pan(.up) }
        if direction.contains(.down) { camera.pan(.down) }
        if direction.contains(.left) { camera.pan(.left) }
        if direction.contains(.right) { camera.pan(.right) }
    }

    /// Aracın dokunmatik ekranında sürükleme başladı.
    public func panGestureBegan() {
        lastPanTranslation = .zero
    }

    /// Sürükleme sürüyor; `translation` hareketin başından beri toplam kayma (nokta).
    public func panGestureChanged(translation: CGPoint) {
        camera.pan(byX: translation.x - lastPanTranslation.x, y: translation.y - lastPanTranslation.y)
        lastPanTranslation = translation
    }

    /// Aracın dokunmatik ekranında iki parmakla yakınlaştırma başladı (iOS 26 ve sonrası).
    public func zoomGestureBegan() {
        lastZoomScale = 1
    }

    /// Yakınlaştırma sürüyor; `scale` hareketin başına göre ölçek (1 = değişmedi).
    public func zoomGestureChanged(scale: Double) {
        guard scale > 0 else { return }
        camera.zoom(by: log2(scale / lastZoomScale))
        lastZoomScale = scale
    }

    /// Kamera durdu; görünen bölgenin istasyonları istenir.
    func cameraDidIdle(_ visible: GeoBoundingBox, zoom: Double) {
        stationFeed.cameraDidIdle(visible, zoom: zoom)
    }
}
