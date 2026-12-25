import CarPlay
import CarPlayKit
import CoreLocation
import NavigationEngine
import OnsarjDomain
import SwiftUI

/// Araç ekranının haritası ve düğmelerinin davranışı. Gerçek araç ekranı (`CarPlayInterface`) ve geliştirme
/// sırasındaki önizleme aynı nesneyi kullanır; yalnızca düğmelerin çizimi farklıdır.
@MainActor
public final class CarPlayMapScreen {
    let model: CarPlayMapModel

    /// - Parameters:
    ///   - navigation: Uygulamanın tek navigasyon oturumu; araç yalnızca dinler.
    ///   - stationRepository: İstasyonların kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı; izin yokken bekler. Araçta izin istenmez.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge.
    public init(
        navigation: NavigationSession,
        stationRepository: any StationRepository,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?
    ) {
        model = CarPlayMapModel(
            navigation: navigation, stationRepository: stationRepository, locationUpdates: locationUpdates,
            initialRegion: initialRegion)
    }

    /// Haritanın SwiftUI görünümü; açık/koyu tema ortamdan gelir.
    public var mapView: some View {
        CarPlayMapView(model: model)
    }

    /// Bir düğmeye basıldı. Kaydırma düğmesi kipi açar; kipin nasıl gösterileceği çağıranın işidir.
    public func perform(_ button: CarPlayMapButton, enterPanning: () -> Void) {
        switch button {
        case .recenter: model.recenter()
        case .zoomIn: model.zoomIn()
        case .zoomOut: model.zoomOut()
        case .pan: enterPanning()
        }
    }

    /// Kaydırma kipindeki yön düğmeleri.
    public func pan(_ direction: CPMapTemplate.PanDirection) {
        model.pan(direction)
    }
}
