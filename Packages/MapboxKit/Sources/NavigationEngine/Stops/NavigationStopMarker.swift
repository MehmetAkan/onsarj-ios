import OnsarjDomain

/// Navigasyon haritasında rotanın geçilmemiş bir durağının işareti (hedef hariç; hedefi SDK çizer).
///
/// - Kullanıcının eklediği ara durak, geçilmemiş ara duraklar arasındaki sırasıyla numaralanır: "1" her zaman
///   sıradaki ara duraktır. Kullanıcının eklediği şarj istasyonu da ara duraktır ve numaralanır.
/// - Planın seçtiği şarj durağı numarasızdır, yeşil şimşekle çizilir.
///
/// Yolda yeniden plan yalnızca geçilmemiş ara noktaları gönderdiği için numara yeni planda da aynı kuralla verilir.
public struct NavigationStopMarker: Sendable, Hashable {
    public enum Kind: Sendable, Hashable {
        /// Kullanıcının ara durağı; numara 1'den başlar.
        case waypoint(number: Int)
        /// Planın seçtiği şarj durağı.
        case charge
    }

    /// Durağın `NavigationRequest.stops` içindeki sırası.
    public let stopIndex: Int
    public let kind: Kind
    public let coordinate: GeoCoordinate

    public init(stopIndex: Int, kind: Kind, coordinate: GeoCoordinate) {
        self.stopIndex = stopIndex
        self.kind = kind
        self.coordinate = coordinate
    }
}

extension NavigationRequest {
    /// Geçilmemiş durakların işaretleri, rota sırasıyla.
    /// - Parameter nextStop: Sıradaki durak (`NavigationStatus.nextStopIndex`); o durak ve sonrası geçilmemiştir.
    public func stopMarkers(fromStop nextStop: Int) -> [NavigationStopMarker] {
        var number = 0
        var markers: [NavigationStopMarker] = []
        for index in stops.indices.dropLast() where index >= nextStop {
            let coordinate = stops[index].coordinate
            if stops[index].isCharge {
                markers.append(NavigationStopMarker(stopIndex: index, kind: .charge, coordinate: coordinate))
            } else {
                number += 1
                markers.append(
                    NavigationStopMarker(stopIndex: index, kind: .waypoint(number: number), coordinate: coordinate))
            }
        }
        return markers
    }
}

extension NavigationSession {
    /// İlk geçilmemiş durak (`NavigationRequest.stops` sırası); yalnızca yönlendirme sürerken ya da bir durakta
    /// beklerken vardır. Durakta beklerken o durak geçilmiş sayılır.
    public var firstUnpassedStopIndex: Int? {
        switch status.phase {
        case .guiding: status.nextStopIndex
        case .arrivedAtStop(let stopIndex): stopIndex + 1
        case .idle, .routing, .arrived, .failed: nil
        }
    }

    /// Haritada gösterilen durak işaretleri: geçilmemiş durakların işaretleri, yönlendirme yokken boş.
    public var stopMarkers: [NavigationStopMarker] {
        guard let request, let firstUnpassedStopIndex else { return [] }
        return request.stopMarkers(fromStop: firstUnpassedStopIndex)
    }
}
