import OnsarjDomain

/// Ön rota isteği: `POST /routes/estimate` gövdesi. Noktalar sıralıdır: başlangıç, duraklar, hedef.
struct RouteEstimateRequestDTO: Codable, Equatable {
    static let path = "/routes/estimate"

    var coordinates: [RouteCoordinateDTO]

    init(coordinates: [RouteCoordinateDTO]) {
        self.coordinates = coordinates
    }

    init(_ coordinates: [GeoCoordinate]) {
        self.coordinates = coordinates.map { RouteCoordinateDTO(latitude: $0.latitude, longitude: $0.longitude) }
    }
}

/// Enlem ve boylam, derece. Alanlar isteğe bağlı çözülür; eksik alan doğrulamada yakalanır.
struct RouteCoordinateDTO: Codable, Equatable {
    let latitude: Double?
    let longitude: Double?
}

/// Ön rota yanıtı: birincil rota ve (varsa) alternatifleri. Alanlar isteğe bağlı çözülür; eksik alan eşlemede
/// (`RouteEstimateMapper`) yakalanır.
struct RouteEstimateDTO: Codable {
    let geometry: LineStringDTO?
    let distanceKm: Double?
    let durationMinutes: Double?
    /// Birincil dışındaki rotalar, öneri sırasıyla; her biri aynı biçimde, kendi `alternatives` alanı yok sayılır.
    /// Yoksa veya boşsa yalnızca birincil rota vardır.
    var alternatives: [RouteEstimateDTO]?
}

/// GeoJSON `LineString`: koordinatlar `[boylam, enlem]` sırasıyla.
struct LineStringDTO: Codable {
    static let type = "LineString"

    let type: String?
    let coordinates: [[Double]]?
}
