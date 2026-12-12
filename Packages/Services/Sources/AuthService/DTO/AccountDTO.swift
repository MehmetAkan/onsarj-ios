/// `GET /me` ve `PATCH /me` yanıtı (`Docs/Backend/account.md`).
///
/// Alanlar isteğe bağlı çözülür; eksik zorunlu alanı `AccountMapper` yakalar ve hangi alan olduğunu söyler.
struct AccountDTO: Codable, Equatable {
    var id: String?
    var supportId: String?
    var fullName: String?
    /// E.164.
    var phoneNumber: String?
    /// `null` veya yoksa e-posta yok.
    var email: String?
    /// ISO 8601.
    var createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, supportId, fullName, phoneNumber, email, createdAt
    }
}
