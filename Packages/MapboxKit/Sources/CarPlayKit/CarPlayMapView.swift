import MapEngine
import NavigationEngine
import SwiftUI

/// Araç ekranının haritası: kullanıcının konumu ve istasyonlar; navigasyon sürerken navigasyon haritası (rota, konum
/// göstergesi, takip kamerası). Yalnızca harita çizer (Apple'ın taban görünüm
/// kuralı, `MapOrnaments.mapOnly`). Açık/koyu tema ortamdan gelir; araç ekranında ortamı aracın kendi ayarı belirler
/// (`CarPlayMapViewController`).
public struct CarPlayMapView: View {
    private let model: CarPlayMapModel

    public init(model: CarPlayMapModel) {
        self.model = model
    }

    public var body: some View {
        Group {
            if model.isNavigating {
                NavigationMap(
                    session: model.navigation, camera: model.navigationCamera, ornaments: .mapOnly,
                    followingLift: Self.followingLift)
            } else {
                stationMap
            }
        }
        .ignoresSafeArea()
        .task { await model.observeLocation() }
    }

    /// Navigasyonda araç okunun görünür alandaki yeri: alt kenardan dörtte bir yukarıda, yani alt üçte birde. Görünür
    /// alan aracın güvenli alanıdır; manevra kartı ve gezinme çubuğu onun dışında kalır, ok kartın sağına düşer.
    static let followingLift: CGFloat = 0.25

    private var stationMap: some View {
        MapView(
            camera: model.camera,
            userLocation: model.userLocation,
            stations: MapStations(
                stations: model.stationFeed.stations,
                clusters: model.stationFeed.clusters,
                onCameraIdle: { [model] visible, zoom in model.cameraDidIdle(visible, zoom: zoom) }
            ),
            ornaments: .mapOnly
        )
        .onAppear { model.stationMapDidAppear() }
    }
}
