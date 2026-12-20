import Foundation

/// Uygulamanın kullandığı açık kaynak ve üçüncü parti paketlerden biri ve lisans metni.
///
/// Metinler paketlerin kendi lisans dosyalarından elle, bir kez kopyalanmıştır (`Resources/license-*.txt`).
/// Her dosyanın başında kaynağı (paket, sürüm, depo, lisans dosyası) yazar; başlık `headerSeparator` satırıyla
/// biter ve ekranda gösterilmez. Paket sürümü değişince dosya yeniden kopyalanır.
struct OpenSourceLicense: Identifiable, Hashable, Sendable {
    /// Kaynak dosyasının adı (uzantısız).
    let id: String
    /// Paketin adı; çevrilmez.
    let name: String

    /// Uygulama derlemesine giren paketler (`Package.resolved`) ve DesignSystem'e kopyalanan simge seti.
    static let all = [
        OpenSourceLicense(id: "license-mapbox-maps-ios", name: "Mapbox Maps SDK for iOS"),
        OpenSourceLicense(id: "license-mapbox-core-maps-ios", name: "Mapbox Core Maps"),
        OpenSourceLicense(id: "license-mapbox-common-ios", name: "Mapbox Common"),
        OpenSourceLicense(id: "license-turf-swift", name: "Turf for Swift"),
        OpenSourceLicense(id: "license-phonenumberkit", name: "PhoneNumberKit"),
        OpenSourceLicense(id: "license-lucide", name: "Lucide Icons"),
    ]

    /// Kaynak başlığını lisans metninden ayıran satır.
    static let headerSeparator = "\n-----\n"

    /// Lisans metni, kaynak başlığı olmadan; dosya bulunamazsa `nil`.
    func text(in bundle: Bundle = .module) -> String? {
        guard
            let url = bundle.url(forResource: id, withExtension: "txt"),
            let contents = try? String(contentsOf: url, encoding: .utf8)
        else { return nil }
        guard let header = contents.range(of: Self.headerSeparator) else { return contents }
        return String(contents[header.upperBound...])
    }

    /// Metni boş satırlardan paragraflara böler; uzun metin tembel bir listede çizilir.
    static func paragraphs(of text: String) -> [String] {
        text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .newlines) }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
}
