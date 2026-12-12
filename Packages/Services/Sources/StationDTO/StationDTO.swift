/// İstasyon listesi yanıtı: `{"stations": [ ... ]}`.
package struct StationListDTO: Codable {
    package var stations: [StationDTO]

    package init(stations: [StationDTO]) {
        self.stations = stations
    }
}

/// Backend'in istasyon kaydı, JSON'daki haliyle. Alanlar isteğe bağlı çözülür; eksik alan eşlemede
/// (`StationMapper`) yakalanır.
package struct StationDTO: Codable {
    package let id: String?
    package let name: String?
    package var network: ChargingNetworkDTO?
    package let coordinate: CoordinateDTO?
    /// `available | partial | unavailable | unknown`; tanınmayan değer `unknown` sayılır.
    package let availability: String?

    package init(
        id: String?, name: String?, network: ChargingNetworkDTO?, coordinate: CoordinateDTO?, availability: String?
    ) {
        self.id = id
        self.name = name
        self.network = network
        self.coordinate = coordinate
        self.availability = availability
    }
}

/// Enlem ve boylam, derece.
package struct CoordinateDTO: Codable {
    package let latitude: Double?
    package let longitude: Double?

    package init(latitude: Double?, longitude: Double?) {
        self.latitude = latitude
        self.longitude = longitude
    }
}
