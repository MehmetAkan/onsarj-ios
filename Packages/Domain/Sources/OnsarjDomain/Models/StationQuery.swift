/// Yakındaki istasyonlar sorgusu: merkez, yarıçap, sıralama ve süzgeçler. Boş küme "hepsi" demektir.
public struct StationQuery: Sendable, Hashable {
    /// Varsayılan arama yarıçapı (m); sözleşmenin sınırı 100–100 000.
    public static let defaultRadiusMeters: Double = 25_000
    /// Varsayılan en çok sonuç sayısı; sözleşmenin sınırı 1–100.
    public static let defaultLimit = 50

    /// Uzaklıkların ölçüldüğü merkez (kullanıcının konumu veya harita merkezi).
    public var origin: GeoCoordinate
    public var radiusMeters: Double
    public var limit: Int
    public var sort: StationSort
    /// En düşük hız sınıfı; `nil` ise hepsi.
    public var minimumSpeed: ChargingSpeed?
    /// En az ünite sayısı; `nil` ise hepsi.
    public var minimumUnits: Int?
    /// Yalnızca bu ağlar; boşsa hepsi.
    public var networkIDs: Set<ChargingNetwork.ID>
    /// Yalnızca en az bir boş ünitesi olanlar.
    public var onlyAvailable: Bool
    /// Yalnızca bu türlerden en az bir konnektörü olanlar; boşsa hepsi.
    public var connectorTypes: Set<ConnectorType>

    public init(
        origin: GeoCoordinate,
        radiusMeters: Double = Self.defaultRadiusMeters,
        limit: Int = Self.defaultLimit,
        sort: StationSort = .distance,
        minimumSpeed: ChargingSpeed? = nil,
        minimumUnits: Int? = nil,
        networkIDs: Set<ChargingNetwork.ID> = [],
        onlyAvailable: Bool = false,
        connectorTypes: Set<ConnectorType> = []
    ) {
        self.origin = origin
        self.radiusMeters = radiusMeters
        self.limit = limit
        self.sort = sort
        self.minimumSpeed = minimumSpeed
        self.minimumUnits = minimumUnits
        self.networkIDs = networkIDs
        self.onlyAvailable = onlyAvailable
        self.connectorTypes = connectorTypes
    }
}
