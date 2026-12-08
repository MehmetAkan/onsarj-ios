import Foundation

/// Ayarlar'daki dış bağlantıların adresleri: destek merkezi, gizlilik politikası, kullanım koşulları.
///
/// Adresler uygulamanın Info.plist'inden okunur; değerleri derleme ayarlarından gelir (`Config/App.xcconfig`). Yalnızca
/// sunucusu olan `http(s)` adresi geçerlidir. Değer yoksa, boşsa veya geçersizse adres `nil` olur ve o satır
/// gösterilmez.
public struct SettingsLinks: Sendable, Equatable {
    /// Info.plist anahtarları.
    public enum Key {
        public static let support = "ONSARJ_SUPPORT_URL"
        public static let privacyPolicy = "ONSARJ_PRIVACY_URL"
        public static let termsOfUse = "ONSARJ_TERMS_URL"
    }

    public let support: URL?
    public let privacyPolicy: URL?
    public let termsOfUse: URL?

    /// - Parameter infoDictionary: Uygulamanın Info.plist sözlüğü (`Bundle.main.infoDictionary`).
    public init(infoDictionary: [String: Any]) {
        support = Self.url(infoDictionary[Key.support])
        privacyPolicy = Self.url(infoDictionary[Key.privacyPolicy])
        termsOfUse = Self.url(infoDictionary[Key.termsOfUse])
    }

    /// Değer sunucusu olan bir `http(s)` adresi mi; değilse `nil`.
    static func url(_ value: Any?) -> URL? {
        guard let string = (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !string.isEmpty,
            let url = URL(string: string),
            let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
            let host = url.host(), !host.isEmpty
        else { return nil }
        return url
    }
}
