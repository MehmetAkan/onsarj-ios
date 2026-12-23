/// Backend'in kümelediği istasyonlar (`GET /stations/map`, `clustered: true`): sayı, kümenin konumu ve kümeye
/// dokununca gidilecek yakınlaşma.
public struct StationCluster: Sendable, Hashable {
    /// Kümedeki istasyon sayısı.
    public let count: Int
    public let coordinate: GeoCoordinate
    /// Kümenin kapsadığı alanın telefon ekranına sığdığı yaklaşık yakınlaşma; backend hesaplar.
    public let expansionZoom: Double

    public init(count: Int, coordinate: GeoCoordinate, expansionZoom: Double) {
        self.count = count
        self.coordinate = coordinate
        self.expansionZoom = expansionZoom
    }
}

/// Haritanın bir bölgesi için backend yanıtı: eşleşme az ise istasyonların kendisi (istemci kümeler), çoksa
/// backend'in kümeleri.
public enum StationMapContent: Sendable, Hashable {
    case stations([Station])
    case clusters([StationCluster])
}
