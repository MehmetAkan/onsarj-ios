// Geçici veri (K-23, K-26): backend hazır olana kadar ad kuralları bu fixture'dan gelir; backend bağlanınca dosya
// silinir.
#if DEBUG
import Foundation

/// `PATCH /me` ad kuralları (sözleşme 1.5.0, `updateMe` açıklaması):
/// - `given_name` ya da `family_name` gelirse `full_name` = ad + boşluk + soyad olarak türetilir. Kayıtlı ad yokken
///   yalnızca `family_name` gelirse `422` (`given_name`). `family_name: ""` soyadı siler; ad silinemez (`given_name`
///   boşsa `422`).
/// - Ad ile soyad birlikte (boşluk dahil) en çok 80 karakter (`given_name`). Boşluklar tek boşluğa indirilir.
/// - Yalnızca `full_name` gelirse ad ve soyad tahmin edilmez, `null` olur; kayıtlı olanla aynıysa değişmez.
/// - `full_name`, ad ya da soyadla aynı istekte gelirse `422` (`full_name`).
enum FixtureNameUpdate {
    static let maxLength = 80

    struct Names: Equatable {
        var full: String?
        var given: String?
        var family: String?

        init(full: String?, given: String?, family: String?) {
            self.full = full
            self.given = given
            self.family = family
        }

        init(_ user: FixtureAuthBackend.User) {
            self.init(full: user.fullName, given: user.givenName, family: user.familyName)
        }
    }

    /// Reddin alanı (`Error.fields`).
    struct Rejection: Error, Equatable {
        let field: String
    }

    static func apply(_ body: [String: Any], to names: Names) -> Result<Names, Rejection> {
        let full = (body["full_name"] as? String).map(collapsed)
        let given = (body["given_name"] as? String).map(collapsed)
        let family = (body["family_name"] as? String).map(collapsed)
        if given != nil || family != nil {
            guard full == nil else { return .failure(Rejection(field: "full_name")) }
            return split(given: given, family: family, current: names)
        }
        guard let full else { return .success(names) }
        guard (1...maxLength).contains(full.count) else { return .failure(Rejection(field: "full_name")) }
        guard full != names.full else { return .success(names) }
        return .success(Names(full: full, given: nil, family: nil))
    }

    private static func split(given: String?, family: String?, current: Names) -> Result<Names, Rejection> {
        guard let given = given ?? current.given, !given.isEmpty else {
            return .failure(Rejection(field: "given_name"))
        }
        let family = (family ?? current.family).flatMap { $0.isEmpty ? nil : $0 }
        let full = family.map { "\(given) \($0)" } ?? given
        guard full.count <= maxLength else { return .failure(Rejection(field: "given_name")) }
        return .success(Names(full: full, given: given, family: family))
    }

    /// Baştaki ve sondaki boşluk atılır, aradakiler tek boşluğa iner.
    private static func collapsed(_ value: String) -> String {
        value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
#endif
