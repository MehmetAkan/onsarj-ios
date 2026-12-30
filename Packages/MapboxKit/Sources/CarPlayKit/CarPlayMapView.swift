import MapEngine
import NavigationEngine
import SwiftUI

/// Araç ekranının haritası: kullanıcının konumu ve istasyonlar; "Başlat"tan önce önizlenen planlar
/// (`CarPlayTripPreview`); navigasyon sürerken navigasyon haritası (rota, konum göstergesi, takip kamerası).
/// Yalnızca harita çizer (Apple'ın taban görünüm kuralı, `MapOrnaments.mapOnly`). Açık/koyu tema ortamdan gelir;
/// araç ekranında ortamı aracın kendi ayarı belirler (`CarPlayMapViewController`).
public struct CarPlayMapView: View {
    private let model: CarPlayMapModel

    public init(model: CarPlayMapModel) {
        self.model = model
    }

    public var body: some View {
        GeometryReader { proxy in
            content(obscured: proxy.safeAreaInsets)
        }
        .task { await model.observeLocation() }
    }

    /// `obscured`: aracın güvenli alanının dışı (gezinme çubuğu, manevra ya da yolculuk kartı).
    private func content(obscured: EdgeInsets) -> some View {
        Group {
            if model.isNavigating {
                NavigationMap(
                    session: model.navigation, camera: model.navigationCamera, ornaments: .mapOnly,
                    followingLift: Self.followingLift)
            } else {
                stationMap(route: model.tripPreview?.mapPreview(obscured: obscured))
            }
        }
        .ignoresSafeArea()
    }

    /// Navigasyonda araç okunun görünür alandaki yeri: alt kenardan dörtte bir yukarıda, yani alt üçte birde. Görünür
    /// alan aracın güvenli alanıdır; manevra kartı ve gezinme çubuğu onun dışında kalır, ok kartın sağına düşer.
    static let followingLift: CGFloat = 0.25

    /// İstasyon haritası; önizleme açıkken planlar (`route`) çizilir, istasyonlar gizlenir.
    private func stationMap(route: MapRoutePreview?) -> some View {
        MapView(
            camera: model.camera,
            userLocation: model.userLocation,
            stations: MapStations(
                stations: model.stationFeed.stations,
                clusters: model.stationFeed.clusters,
                onCameraIdle: { [model] visible, zoom in model.cameraDidIdle(visible, zoom: zoom) }
            ),
            route: route,
            ornaments: .mapOnly
        )
        .onAppear { model.stationMapDidAppear() }
    }
}
