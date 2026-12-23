import Foundation

/// Kullanıcının kaydettiği yer. Ev ve iş tekildir: yenisi kaydedilince eskisinin yerini alır.
public struct SavedPlace: Sendable, Hashable, Identifiable {
    /// Kaydın tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    /// Yerin türü. Kayıttan sonra değiştirilemez.
    public enum Kind: Sendable, Hashable, CaseIterable {
        case home
        case work
        case other
    }

    /// Ad ve adresin en çok uzunlukları (karakter).
    public static let maximumNameLength = 80
    public static let maximumAddressLength = 300

    public let id: ID
    public let kind: Kind
    /// Kayıt adı. Ev ve işte ekran türün adını gösterir; bu ad ikincil satırdadır.
    public let name: String
    public let address: String?
    public let coordinate: GeoCoordinate
    public let createdAt: Date

    public init(id: ID, kind: Kind, name: String, address: String?, coordinate: GeoCoordinate, createdAt: Date) {
        self.id = id
        self.kind = kind
        self.name = name
        self.address = address
        self.coordinate = coordinate
        self.createdAt = createdAt
    }

    /// Rota noktası olarak yer. Gösterim adını ekran verir: ev ve işte türün yerelleştirilmiş adı (Domain metin
    /// taşımaz), diğerlerinde kayıt adı. Alt satır adrestir; adres yoksa ve gösterim adı kayıt adından farklıysa kayıt
    /// adıdır.
    public func routePoint(named displayName: String) -> RoutePoint {
        let subtitle = address ?? (displayName == name ? nil : name)
        return RoutePoint(kind: .place(name: displayName, subtitle: subtitle, coordinate: coordinate))
    }

    /// Kaydedilebilir ad: baştaki ve sondaki boşluklar atılır; boşsa ya da `maximumNameLength`'i aşıyorsa `nil`.
    public static func validName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumNameLength else { return nil }
        return trimmed
    }

    /// Gönderilecek adres: boşluklar atılır; boşsa `nil`, uzunsa `maximumAddressLength` karaktere kısaltılır.
    public static func storedAddress(_ address: String?) -> String? {
        guard let trimmed = address?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return String(trimmed.prefix(maximumAddressLength))
    }
}
