import Foundation
import Localization

/// Uygulamanın adı, sürümü ve derleme numarası; `Info.plist`'ten okunur (`MARKETING_VERSION`,
/// `CURRENT_PROJECT_VERSION`).
struct AppInfo {
    let name: String
    let version: String
    let build: String

    init(bundle: Bundle) {
        name = Self.string(bundle, "CFBundleDisplayName") ?? Self.string(bundle, "CFBundleName") ?? ""
        version = Self.string(bundle, "CFBundleShortVersionString") ?? ""
        build = Self.string(bundle, "CFBundleVersion") ?? ""
    }

    /// "Sürüm 1.0 (1)".
    var versionText: String {
        String(format: String(localized: "settings.version", bundle: .onsarj), version, build)
    }

    private static func string(_ bundle: Bundle, _ key: String) -> String? {
        bundle.object(forInfoDictionaryKey: key) as? String
    }
}
