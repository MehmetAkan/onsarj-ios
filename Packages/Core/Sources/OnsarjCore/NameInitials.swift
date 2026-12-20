import Foundation

/// Ad rozetindeki baş harfler: ilk ve son kelimenin ilk harfi; tek kelimede yalnızca ilk harf.
///
/// Büyük harfe çevirme dile göredir: Türkçede "i" → "İ", "ı" → "I" olur. Kayıttaki ad adımı ve profil aynı kuralı
/// kullanır.
public enum NameInitials {
    public static func initials(of fullName: String, locale: Locale) -> String {
        let words = fullName.split(whereSeparator: \.isWhitespace)
        guard let first = words.first?.first else { return "" }
        guard words.count > 1, let last = words.last?.first else { return capitalized(first, locale) }
        return capitalized(first, locale) + capitalized(last, locale)
    }

    private static func capitalized(_ character: Character, _ locale: Locale) -> String {
        String(character).uppercased(with: locale)
    }
}
