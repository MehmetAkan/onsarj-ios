import MapEngine
import OnsarjDomain

extension StopEditModel {
    /// Haritadaki işaretler: düzenlenen durak, süzgeçlere uyan alternatifler (kart sırasıyla) ve seçili kartın
    /// istasyonu. Durağın istasyonu yoksa `nil`.
    var mapStopEdit: MapRoutePlan.StopEdit? {
        guard let station = stop.station else { return nil }
        let availability = stop.charging.map {
            StationAvailability(available: $0.availableCount, total: $0.totalCount)
        }
        return MapRoutePlan.StopEdit(
            current: .init(
                stationID: station.id, coordinate: stop.coordinate, availability: availability ?? station.availability),
            alternatives: message == nil
                ? visibleAlternatives.map {
                    .init(
                        stationID: $0.id, coordinate: $0.station.coordinate,
                        availability: StationAvailability(available: $0.availableCount, total: $0.totalCount))
                } : [],
            selectedStationID: selectedStationID)
    }

    /// Kameranın yakınlaştığı nokta: seçili kartın istasyonu; açıklama kartında düzenlenen durak.
    var mapFocus: MapRoutePreview.Focus {
        MapRoutePreview.Focus(
            coordinate: selectedAlternative?.station.coordinate ?? stop.coordinate, revision: 0,
            zoom: MapRoutePreview.Focus.streetZoom)
    }
}
