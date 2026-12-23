/// Bir noktanın çevresinde, belirli türdeki bir yer (ana sayfada "Restoranlar" çipinin listesi).
///
/// Sonuçlar cihazda kalıcı saklanmaz (K-29 ek notu); kimlik yalnızca listede satırı ayırmak içindir.
public struct NearbyPlace: Sendable, Hashable, Identifiable {
    /// Sağlayıcının yer kimliği.
    public let id: String
    public let name: String
    /// Adres; yoksa `nil`.
    public let address: String?
    public let coordinate: GeoCoordinate
    /// Arama noktasına uzaklık (km); bilinmiyorsa `nil`.
    public let distanceKm: Double?

    public init(id: String, name: String, address: String?, coordinate: GeoCoordinate, distanceKm: Double?) {
        self.id = id
        self.name = name
        self.address = address
        self.coordinate = coordinate
        self.distanceKm = distanceKm
    }

    /// Yer kartı ve rota için nokta: ad ve adres.
    public var routePoint: RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: address, coordinate: coordinate))
    }
}
