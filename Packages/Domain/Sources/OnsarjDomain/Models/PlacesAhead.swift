/// Süren yolculuğun planında, aracın önündeki yerler (`GET /journeys/{id}/places-ahead`). Sunucu planın çizgisini
/// bilir: geride kalan ve rotadan izin verilenden uzak yerler gelmez. Sonuçlar cihazda kalıcı saklanmaz (K-29 ek notu).
public struct PlacesAhead: Sendable, Hashable {
    /// Rota boyunca yakından uzağa.
    public let places: [PlaceAhead]
    /// Aramanın yapıldığı plan; navigasyonun izlediği plandan farklıysa sonuç o rotaya ait değildir.
    public let planID: RoutePlan.ID

    public init(places: [PlaceAhead], planID: RoutePlan.ID) {
        self.places = places
        self.planID = planID
    }
}

/// Aracın önündeki bir yer ve rotaya göre yeri.
public struct PlaceAhead: Sendable, Hashable, Identifiable {
    public let place: NearbyPlace
    /// Aramanın yapıldığı konumdan yerin hizasına kadar rota boyunca mesafe (m).
    public let distanceAlongRouteMeters: Double
    /// Yerin rotaya kuş uçuşu en kısa uzaklığı (m); sapma süresi değildir.
    public let routeOffsetMeters: Double

    public init(place: NearbyPlace, distanceAlongRouteMeters: Double, routeOffsetMeters: Double) {
        self.place = place
        self.distanceAlongRouteMeters = distanceAlongRouteMeters
        self.routeOffsetMeters = routeOffsetMeters
    }

    public var id: String { place.id }
}
