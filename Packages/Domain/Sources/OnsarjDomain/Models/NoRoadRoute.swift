/// Plan çıkmayan işte karayolu sorununun ayrıntısı (backend `PlanWarning.reason` ve `waypoint_index`, yalnızca
/// `no_road_route` uyarısında). Ekran hangi noktanın sorunlu olduğunu ve nedenini söylemek için kullanır.
public struct NoRoadRoute: Sendable, Hashable {
    /// Karayolu bulunamamasının nedeni.
    public enum Reason: String, Sendable, Hashable, CaseIterable {
        /// Nokta yola bağlanamıyor (ör. denizde, yola 5 km'den uzak).
        case tooFarFromRoad = "too_far_from_road"
        /// Nokta hizmet bölgesinin dışında (en yakın şarj istasyonuna 300 km'den uzak).
        case outsideServiceArea = "outside_service_area"
        /// İki nokta arasında, seçilen kaçınmalarla, karayolu yok.
        case noRoadConnection = "no_road_connection"
    }

    /// Nedeni; backend vermediyse ya da değer tanınmıyorsa `nil` (genel mesaj gösterilir).
    public let reason: Reason?
    /// Sorunlu noktanın sırası: 0 başlangıç, ardından ara noktalar, en sonda hedef. Karayolu iki nokta arasında
    /// yoksa ilk noktanın sırasıdır. Belirlenemediyse `nil`.
    public let pointIndex: Int?

    public init(reason: Reason? = nil, pointIndex: Int? = nil) {
        self.reason = reason
        self.pointIndex = pointIndex
    }
}
