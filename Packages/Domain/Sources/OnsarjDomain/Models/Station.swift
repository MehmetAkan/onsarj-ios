/// Bir şarj istasyonu: haritada pin olarak görünen en küçük birim (`GET /stations/map` özeti).
public struct Station: Sendable, Hashable, Identifiable {
    /// İstasyonun tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    /// Kullanıcıya gösterilen ad.
    public let name: String
    /// İstasyonu işleten şarj ağı; backend ağı bilmiyorsa `nil`. O zaman başlıkta yalnızca istasyonun adı durur
    /// ve pinde logo yerine şimşek çizilir.
    public let network: ChargingNetwork?
    public let coordinate: GeoCoordinate
    public let availability: StationAvailability

    public init(
        id: ID,
        name: String,
        network: ChargingNetwork?,
        coordinate: GeoCoordinate,
        availability: StationAvailability
    ) {
        self.id = id
        self.name = name
        self.network = network
        self.coordinate = coordinate
        self.availability = availability
    }
}
