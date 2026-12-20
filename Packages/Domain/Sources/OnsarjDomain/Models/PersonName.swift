import Foundation

/// Kişinin adı ve soyadı, ayrı alanlar olarak.
///
/// Backend adı tek alan olarak tutar (`full_name`, `UserAccount.fullName`); istemci iki alan gösterir. Kurallar
/// (kayıttaki ad adımı ve Profili düzenle aynı kuralı kullanır, Android de):
/// - Birleştirme: "Ad Soyad", tek boşlukla, her alan kırpılmış. Her alan en az bir harf içerir; birleşik ad
///   `UserAccount.nameLengthRange` sınırını aşamaz. Karakter süzülmez (kesme işareti, tire ve boşluk geçerlidir).
/// - Ayırma: kayıtlı adın son kelimesi soyad, öncesi addır ("Mehmet Ali Yılmaz" → "Mehmet Ali" + "Yılmaz"); tek
///   kelimede yalnızca ad dolar.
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

    /// İki alan da geçerli ve birleşik ad sınır içindeyse backend'e gidecek ad; değilse `nil`.
    public var fullName: String? {
        let first = Self.trimmed(first)
        let last = Self.trimmed(last)
        guard Self.isValid(first), Self.isValid(last), !isTooLong else { return nil }
        return "\(first) \(last)"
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
