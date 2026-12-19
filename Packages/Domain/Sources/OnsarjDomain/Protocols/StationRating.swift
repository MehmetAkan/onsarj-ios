/// İstasyon oyları: topluluk özeti ve kullanıcının 1–5 oyu. Yalnızca puan vardır, yorum yoktur.
///
/// Oy yazmak yalnızca hesaplı kullanıcıya açıktır (K-30); misafirin isteği istemcinin genel kayıt sinyaliyle biter.
/// İstasyon yoksa `StationRepositoryError.stationNotFound`.
public protocol StationRating: Sendable {
    /// Topluluk özeti ve dağılımı; hiç oy yoksa `nil`.
    func rating(of id: Station.ID) async throws -> RatingDistribution?

    /// Oy verir ya da oyu değiştirir. `score` 1–5 dışındaysa istek gönderilmez, `nil` döner. Güncel özeti döner.
    func rate(_ id: Station.ID, score: Int) async throws -> RatingDistribution?

    /// Kullanıcının oyunu siler; oy yoksa etkisizdir.
    func removeRating(of id: Station.ID) async throws
}
