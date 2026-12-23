/// Haritada dokunulan yerin ayrıntısı (`GET /places/details`). Eşleştirme sunucudadır ve katıdır: yakında aynı adlı
/// **tek** yer yoksa yanlış yerin bilgisi yerine `PlaceSearchError.notFound` döner. Sonuç saklanmaz.
public protocol PlaceDetailsProviding: Sendable {
    /// - Parameters:
    ///   - name: Yerin haritadaki adı.
    ///   - coordinate: Haritadaki simgenin konumu.
    /// - Throws: `PlaceSearchError` (eşleşme yok `notFound`, sağlayıcı yok `unavailable`, bağlantı yok `offline`…).
    func details(name: String, coordinate: GeoCoordinate) async throws -> PlaceDetails
}
