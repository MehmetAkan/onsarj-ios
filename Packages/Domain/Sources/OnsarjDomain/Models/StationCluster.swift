/// Backend'in kümelediği istasyonlar (`GET /stations/map`, `clustered: true`): sayı ve kümenin konumu.
public struct StationCluster: Sendable, Hashable {
    /// Kümedeki istasyon sayısı.
    public let count: Int
    public let coordinate: GeoCoordinate

    public init(count: Int, coordinate: GeoCoordinate) {
        self.count = count
        self.coordinate = coordinate
    }
}

/// Haritanın bir bölgesi için backend yanıtı: eşleşme az ise istasyonların kendisi (istemci kümeler), çoksa
/// backend'in kümeleri.
public enum StationMapContent: Sendable, Hashable {
    case stations([Station])
    case clusters([StationCluster])
}
