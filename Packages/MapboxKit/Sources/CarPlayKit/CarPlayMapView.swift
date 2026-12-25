import MapEngine
import SwiftUI

/// Araç ekranının haritası: kullanıcının konumu ve istasyonlar. Yalnızca harita çizer (Apple'ın taban görünüm
/// kuralı, `MapOrnaments.mapOnly`). Açık/koyu tema ortamdan gelir; araç ekranında ortamı aracın kendi ayarı belirler
/// (`CarPlayMapViewController`).
public struct CarPlayMapView: View {
    private let model: CarPlayMapModel

    public init(model: CarPlayMapModel) {
        self.model = model
    }

    public var body: some View {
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
        .ignoresSafeArea()
        .task { await model.observeLocation() }
    }
}
