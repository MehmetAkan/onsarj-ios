/// Rotada yer aramasına özgü hatalar; bağlantı ve sağlayıcı hataları `PlaceSearchError` olarak gelir.
public enum PlacesAheadError: Error, Sendable, Hashable {
    /// Konum rotadan uzak (`409 off_route`).
    case offRoute
    /// Planın süresi dolmuş (`409 plan_unavailable`).
    case planUnavailable
    /// Yolculuk bitmiş ya da bulunamıyor (`404`).
    case journeyEnded
}
