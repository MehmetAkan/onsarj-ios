/// Şarj istasyonlarının kaynağı. Harita için kutudaki istasyonlar (ya da backend'in kümeleri) süzülmeden döner;
/// yakındaki istasyonlar listesi sorgunun süzgeçleriyle gelir.
public protocol StationRepository: Sendable {
    /// Kutunun içindeki istasyonlar ya da, çoksa, backend'in kümeleri. `zoom` haritanın yakınlaşma düzeyidir
    /// (0–22); backend kümeleri ona göre kurar.
    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent

    /// Bir istasyonun detayı. İstasyon yoksa `StationRepositoryError.stationNotFound`.
    func stationDetail(_ id: Station.ID) async throws -> StationDetail

    /// Sorgunun merkezine yakın istasyonlar: süzülmüş, sıralanmış ve `limit` ile sınırlanmış.
    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem]
}
