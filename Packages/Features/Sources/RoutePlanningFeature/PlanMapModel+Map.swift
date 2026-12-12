import MapEngine
import OnsarjDomain

extension PlanMapModel {
    /// Haritanın "Haritada plan" kipi: seçili kart şarj durağıysa istasyonu vurgulu çizilir.
    var mapStopFocus: MapRoutePlan.StopFocus {
        guard let stop = selectedStop, let station = stop.station else { return MapRoutePlan.StopFocus(selected: nil) }
        let availability = stop.charging.map {
            StationAvailability(available: $0.availableCount, total: $0.totalCount)
        }
        return MapRoutePlan.StopFocus(
            selected: .init(
                stationID: station.id, coordinate: stop.coordinate, availability: availability ?? station.availability))
    }

    /// Kameranın yakınlaştığı nokta: seçili durak, sokak düzeyinde.
    var mapFocus: MapRoutePreview.Focus? {
        selectedStop.map {
            MapRoutePreview.Focus(coordinate: $0.coordinate, revision: 0, zoom: MapRoutePreview.Focus.streetZoom)
        }
    }
}
