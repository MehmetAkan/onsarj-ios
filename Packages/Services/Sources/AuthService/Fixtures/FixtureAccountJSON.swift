// Geçici veri (K-23, K-26): `FixtureAccountRepository`'nin JSON'u; backend bağlanınca silinir.
//
// DEĞERLER ÖRNEKTİR. Biçim `Docs/Backend/account.md`'deki `GET /me` yanıtıyla aynıdır.
#if DEBUG
/// Oturum açmış örnek kullanıcının `GET /me` yanıtı.
let fixtureAccountJSON = """
    {
      "id": "usr_fixture_01",
      "supportId": "3052735",
      "fullName": "Mehmet Yılmaz",
      "phoneNumber": "+905321234567",
      "email": null,
      "createdAt": "2026-09-14T08:30:00Z"
    }
    """
#endif
