import Foundation

/// Kişinin adı ve soyadı, ayrı alanlar olarak.
///
/// Backend ad ve soyadı ayrı tutar (`given_name`, `family_name`, 1.5.0) ve `full_name`'i bunlardan üretir; istemci
/// kaydederken iki alanı gönderir (`AccountRepository.updateName`). Kurallar (kayıttaki ad adımı ve Profili düzenle
/// aynı kuralı kullanır, Android de):
/// - Kayıt: her alan kırpılır ve en az bir harf içerir; birleşik ad ("Ad Soyad", tek boşlukla)
///   `UserAccount.nameLengthRange` sınırını aşamaz. Karakter süzülmez (kesme işareti, tire ve boşluk geçerlidir).
/// - Ayırma (yalnızca ad ve soyadı ayrı kayıtlı olmayan eski hesaplarda, gösterim için): kayıtlı adın son kelimesi
///   soyad, öncesi addır ("Mehmet Ali Yılmaz" → "Mehmet Ali" + "Yılmaz"); tek kelimede yalnızca ad dolar.
public struct PersonName: Equatable, Sendable {
    public var first: String
    public var last: String

    /// Tek alanın ve birleşik adın en fazla uzunluğu.
    public static var maxLength: Int {
        UserAccount.nameLengthRange.upperBound
    }

    public init(first: String, last: String) {
        self.first = first
        self.last = last
    }

    /// Kayıtlı tek parça adı ad ve soyada ayırır; ad yoksa iki alan da boştur.
    public init(fullName: String?) {
        let words = (fullName ?? "").split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.count > 1, let last = words.last else {
            self.init(first: words.first ?? "", last: "")
            return
        }
        self.init(first: words.dropLast().joined(separator: " "), last: last)
    }

    /// İki alan da geçerli ve birleşik ad sınır içindeyse birleşik ad ("Ad Soyad"); değilse `nil`.
    public var fullName: String? {
        let first = Self.trimmed(first)
        let last = Self.trimmed(last)
        guard Self.isValid(first), Self.isValid(last), !isTooLong else { return nil }
        return "\(first) \(last)"
    }

    /// İki alan da geçerli ve birleşik ad sınır içindeyse kırpılmış hali (backend'e giden ad ve soyad); değilse
    /// `nil`.
    public var normalized: PersonName? {
        guard fullName != nil else { return nil }
        return PersonName(first: Self.trimmed(first), last: Self.trimmed(last))
    }

    /// Birleşik ad sınırı aşıyor.
    public var isTooLong: Bool {
        "\(Self.trimmed(first)) \(Self.trimmed(last))".count > Self.maxLength
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Kırpılmış değer en az bir harf içerir.
    private static func isValid(_ trimmed: String) -> Bool {
        trimmed.contains(where: \.isLetter)
    }
}
