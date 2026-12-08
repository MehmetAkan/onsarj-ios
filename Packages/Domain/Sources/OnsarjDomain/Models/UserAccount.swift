import Foundation

/// Oturum açmış kullanıcının hesabı.
///
/// Hesap kaydı backend'den gelir (K-26, `Docs/Backend/account.md`). Telefon numarası hesabın giriş kimliğidir ve
/// uygulamadan değiştirilemez; ad ve e-posta değiştirilebilir. Değişikliklerin sınırları `nameLengthRange` ve
/// `isValidEmail(_:)`'dir; backend de aynı kuralları uygular.
public struct UserAccount: Sendable, Equatable, Identifiable {
    /// Hesabın tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    /// Destek ekibine söylenen kısa, yalnızca rakamlardan oluşan kimlik (ör. "3052735").
    public let supportID: String
    public let fullName: String
    /// E.164 biçiminde telefon numarası (ör. "+905321234567").
    public let phoneNumber: String
    /// İsteğe bağlı e-posta adresi.
    public let email: String?
    public let createdAt: Date

    public init(
        id: ID,
        supportID: String,
        fullName: String,
        phoneNumber: String,
        email: String?,
        createdAt: Date
    ) {
        self.id = id
        self.supportID = supportID
        self.fullName = fullName
        self.phoneNumber = phoneNumber
        self.email = email
        self.createdAt = createdAt
    }
}

extension UserAccount {
    /// Ad soyadın uzunluk sınırları; baştaki ve sondaki boşluklar sayılmaz.
    public static let nameLengthRange = 2...60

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
