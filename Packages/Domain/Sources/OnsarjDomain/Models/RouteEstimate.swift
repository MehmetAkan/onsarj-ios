/// Noktalar arasındaki ön rota: haritada "Tahmini rota" olarak çizilen çizgi, uzunluğu ve süresi.
///
/// Şarj hesabı içermez; şarj durakları ve batarya tahmini planın işidir.
public struct RouteEstimate: Sendable, Hashable {
    /// Rotanın çizgisi, başlangıçtan hedefe.
    public let geometry: [GeoCoordinate]
    public let distanceKm: Double
    public let durationMinutes: Double

    public init(geometry: [GeoCoordinate], distanceKm: Double, durationMinutes: Double) {
        self.geometry = geometry
        self.distanceKm = distanceKm
        self.durationMinutes = durationMinutes
    }
}
