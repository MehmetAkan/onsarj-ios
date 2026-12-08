/// `PATCH /me` gövdesi. Yalnızca gönderilen alanlar değişir.
///
/// `email` üç halde gönderilir: alan yok (değişmez), dizge (yeni adres) veya `null` (e-posta kaldırılır).
struct UpdateAccountRequestDTO: Encodable, Equatable {
    /// E-posta alanının istekteki hali.
    enum EmailChange: Equatable {
        case set(String)
        case remove
    }

    var fullName: String?
    var email: EmailChange?

    private enum CodingKeys: String, CodingKey {
        case fullName, email
    }

    /// Ad soyadı değiştiren istek.
    init(fullName: String) {
        self.fullName = fullName
    }

    /// E-postayı değiştiren veya (`nil`) kaldıran istek.
    init(email: String?) {
        self.email = email.map(EmailChange.set) ?? .remove
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(fullName, forKey: .fullName)
        switch email {
        case .set(let address): try container.encode(address, forKey: .email)
        case .remove: try container.encodeNil(forKey: .email)
        case nil: break
        }
    }
}
