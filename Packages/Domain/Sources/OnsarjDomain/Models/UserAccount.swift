import Foundation

/// Oturum açmış kullanıcının hesabı.
///
/// Hesap kaydı backend'den gelir (`GET /me`, şema `User`). Telefon numarası hesabın giriş kimliğidir ve uygulamadan
/// değiştirilemez; ad ve e-posta değiştirilebilir. Değişikliklerin sınırları `nameLengthRange` ve
/// `isValidEmail(_:)`'dir; backend de aynı kuralları uygular.
///
/// Sözleşmede olmayan alanlar `nil` gelir: kısa destek kimliği ve e-posta (`Docs/Backend/api-inceleme.md` 2.1). Ad,
/// kayıt akışı ad adımında yarıda kalırsa `nil`'dir. Ad ve soyad ayrı da gelir (`given_name`, `family_name`, 1.5.0);
/// eski hesaplarda yalnızca `fullName` doludur, ayrım o zaman tahmin edilir (`personName`).
public struct UserAccount: Sendable, Equatable, Identifiable {
    /// Hesabın tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    /// Destek ekibine söylenen kısa, yalnızca rakamlardan oluşan kimlik (ör. "3052735"); backend vermiyorsa `nil`.
    public let supportID: String?
    /// Ad soyad; henüz girilmediyse `nil`. Ad ve soyad ayrı saklanıyorsa sunucu bunları birleştirerek üretir.
    public let fullName: String?
    /// Ad; eski hesapta (yalnızca `fullName` kayıtlı) `nil`.
    public let givenName: String?
    /// Soyad; eski hesapta ya da soyad girilmemişse `nil`.
    public let familyName: String?
    /// E.164 biçiminde telefon numarası (ör. "+905321234567").
    public let phoneNumber: String
    /// İsteğe bağlı e-posta adresi.
    public let email: String?
    public let createdAt: Date

    public init(
        id: ID,
        supportID: String?,
        fullName: String?,
        givenName: String? = nil,
        familyName: String? = nil,
        phoneNumber: String,
        email: String?,
        createdAt: Date
    ) {
        self.id = id
        self.supportID = supportID
        self.fullName = fullName
        self.givenName = givenName
        self.familyName = familyName
        self.phoneNumber = phoneNumber
        self.email = email
        self.createdAt = createdAt
    }
}

extension UserAccount {
    /// Ad ve soyad, ekranda iki alan olarak. Hesapta ayrı kayıtlıysa onlar; eski hesapta `fullName` son kelimeden
    /// ayrılır (`PersonName(fullName:)`). Tahmin yalnızca gösterim içindir; sürücü kaydetmeden sunucuya yazılmaz.
    public var personName: PersonName {
        guard let givenName, !givenName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return PersonName(fullName: fullName)
        }
        return PersonName(first: givenName, last: familyName ?? "")
    }

    /// Ad soyadın uzunluk sınırları; baştaki ve sondaki boşluklar sayılmaz. Sözleşmedeki `PATCH /me` `full_name`
    /// sınırıdır (1–80).
    public static let nameLengthRange = 1...80

    /// Ad soyad, boşlukları kırpıldıktan sonra sınırların içinde mi.
    public static func isValidName(_ name: String) -> Bool {
        nameLengthRange.contains(name.trimmingCharacters(in: .whitespacesAndNewlines).count)
    }

    /// Basit e-posta denetimi: boşluk yok, tek `@`, `@`'den önce en az bir karakter, sonrasında başında ve sonunda
    /// olmayan en az bir nokta. Adresin gerçekten var olduğunu denetlemez.
    public static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains(where: \.isWhitespace) else { return false }
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, let local = parts.first, let domain = parts.last, !local.isEmpty else { return false }
        guard let dot = domain.firstIndex(of: "."), dot != domain.startIndex else { return false }
        return domain.last != "." && !domain.contains("..")
    }
}
