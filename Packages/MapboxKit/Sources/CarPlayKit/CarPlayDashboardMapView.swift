import MapEngine
import NavigationEngine
import SwiftUI

/// Gösterge panelinin küçük haritası. Yalnızca harita çizer (`mapOnly`); düğme ve yazı yoktur, sıradaki dönüşü ve
/// kısayol düğmelerini panelde Apple çizer.
public struct CarPlayDashboardMapView: View {
    private let model: CarPlayDashboardMapModel

    public init(model: CarPlayDashboardMapModel) {
        self.model = model
    }

    public var body: some View {
        Group {
            if model.isNavigating {
                NavigationMap(session: model.navigation, camera: model.navigationCamera, ornaments: .mapOnly)
            } else {
                MapView(camera: model.camera, userLocation: model.userLocation, ornaments: .mapOnly)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .task { await model.observeLocation() }
    }
}
