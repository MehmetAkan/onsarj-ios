import Foundation

/// Backend'in adresi ve isteklerde giden uygulama kimliği.
///
/// Adres Info.plist'teki `ONSARJ_API_BASE_URL` anahtarından okunur (değeri `Config/*.xcconfig`'teki aynı adlı
/// ayardan gelir). Adres boş ya da geçersizse `baseURL` `nil`'dir: Debug'da açılışta `assertionFailure` durdurur,
/// Release'de her istek `APIError.configurationMissing` ile biter.
public struct APIConfiguration: Sendable, Equatable {
    /// Info.plist anahtarı.
    public static let infoKey = "ONSARJ_API_BASE_URL"

    /// Sürüm önekiyle birlikte kök adres (ör. `https://testapi.onsarj.co/v1`); geçersizse `nil`.
    public let baseURL: URL?
    /// `User-Agent` başlığı: "Onsarj/1.0 (42; iOS 18.2)".
    public let userAgent: String

    public init(baseURL: URL?, userAgent: String) {
        self.baseURL = baseURL
        self.userAgent = userAgent
    }

    /// Uygulama paketinin Info.plist'inden okur. Adres geçersizse Debug'da durdurur.
    public static func fromInfoPlist(_ bundle: Bundle = .main) -> APIConfiguration {
        let raw = bundle.object(forInfoDictionaryKey: infoKey) as? String ?? ""
        let baseURL = validatedBaseURL(raw)
        if baseURL == nil {
            assertionFailure("\(infoKey) tanımsız veya geçersiz; Config/*.xcconfig'e eklenmeli.")
        }
        return APIConfiguration(baseURL: baseURL, userAgent: userAgent(bundle))
    }

    /// Adres geçerli mi: `https` ve ana makine adı dolu. Yerel geliştirme sunucusu (`localhost`, `127.0.0.1`) için
    /// `http` da kabul edilir (sözleşmedeki "Yerel geliştirme" sunucusu).
    static func validatedBaseURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let host = url.host(), !host.isEmpty,
            let scheme = url.scheme?.lowercased()
        else { return nil }
        switch scheme {
        case "https": return url
        case "http" where ["localhost", "127.0.0.1"].contains(host): return url
        default: return nil
        }
    }

    /// "Onsarj/<sürüm> (<derleme>; <işletim sistemi> <sürüm>)"
    static func userAgent(_ bundle: Bundle) -> String {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        let os = ProcessInfo.processInfo.operatingSystemVersion
        #if os(iOS)
        let system = "iOS"
        #else
        let system = "macOS"
        #endif
        return "Onsarj/\(version) (\(build); \(system) \(os.majorVersion).\(os.minorVersion).\(os.patchVersion))"
    }
}
