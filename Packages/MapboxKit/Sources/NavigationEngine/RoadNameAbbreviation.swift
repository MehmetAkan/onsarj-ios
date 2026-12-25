import Foundation

/// Yön kartındaki yol adı: yolun türünü kısaltılmış haliyle yazar ("Akçam Caddesi" → "Akçam Cad.").
///
/// Yalnızca tür sözcükleri kısaltılır; ad sözcükleri ve "Yolu", "Otoyolu" gibi kısaltması yaygın olmayan türler
/// olduğu gibi kalır. Biçim Türkiye'deki harita ve adres yazımında yaygın olan "Sok.", "Cad." biçimidir; resmî bir
/// standart yoktur. Adı olmayan yolda yolun numarası ("D-400") gösterilir; ikisi de yoksa ad yoktur, metin
/// uydurulmaz.
enum RoadNameAbbreviation {
    /// - Parameters:
    ///   - names: Yolun adları (SDK'nın `RouteStep.names`); ilki kullanılır.
    ///   - codes: Yolun numaraları (SDK'nın `RouteStep.codes`).
    static func roadName(names: [String]?, codes: [String]?) -> String? {
        if let name = firstNonEmpty(names) { return abbreviated(name) }
        return firstNonEmpty(codes)
    }

    static func abbreviated(_ name: String) -> String {
        name.split(separator: " ", omittingEmptySubsequences: true)
            .map { word in abbreviations[word.lowercased(with: turkish)] ?? String(word) }
            .joined(separator: " ")
    }

    private static func firstNonEmpty(_ values: [String]?) -> String? {
        values?.lazy.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty }
    }

    private static let turkish = Locale(identifier: "tr_TR")

    /// Küçük harfli (Türkçe kurallarıyla) tür sözcüğü → kısaltması.
    private static let abbreviations: [String: String] = [
        "sokak": "Sok.", "sokağı": "Sok.",
        "cadde": "Cad.", "caddesi": "Cad.",
        "bulvar": "Bul.", "bulvarı": "Bul.",
        "mahalle": "Mah.", "mahallesi": "Mah.",
        "meydan": "Mey.", "meydanı": "Mey.",
    ]
}
