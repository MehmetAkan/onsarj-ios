import Foundation

/// Sözleşmenin JSON kodlaması.
///
/// Alan adları dönüştürülmez (`snake_case` ↔ camelCase yok): DTO'lar `CodingKeys` ile belgedeki adlara açıkça
/// eşlenir, böylece adlar kodda aranabilir kalır. Tarihler RFC 3339'dur; kesirli saniyeli ("…T10:30:00.123Z") ve
/// kesirsiz ("…T10:30:00Z") ikisi de okunur, istekte kesirsiz ve UTC yazılır.
public enum APIJSON {
    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = date(from: text) else {
                throw DecodingError.dataCorruptedError(
                    in: container, debugDescription: "RFC 3339 tarih bekleniyordu.")
            }
            return date
        }
        return decoder
    }

    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.formatted(Date.ISO8601FormatStyle()))
        }
        return encoder
    }

    /// RFC 3339 tarih; kesirli ve kesirsiz saniye, `Z` ya da saat farkı.
    static func date(from text: String) -> Date? {
        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text) {
            return date
        }
        return try? Date.ISO8601FormatStyle().parse(text)
    }
}
