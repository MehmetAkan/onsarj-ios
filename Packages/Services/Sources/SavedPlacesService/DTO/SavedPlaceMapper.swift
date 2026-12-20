import Foundation
import OnsarjDomain

/// `SavedPlaceDTO` ↔ Domain. Kimliği, bilinen türü, adı, geçerli koordinatı ya da tarihi olmayan kayıt geçersizdir:
/// listede atlanır, tek kayıt yanıtında `SavedPlaceError.unavailable` olur.
enum SavedPlaceMapper {
    static func places(from dto: SavedPlaceListDTO) -> [SavedPlace] {
        (dto.places ?? []).compactMap(place(from:))
    }

    static func place(from dto: SavedPlaceDTO) -> SavedPlace? {
        guard let id = nonEmpty(dto.id), let kind = dto.kind.flatMap(kind(from:)), let name = nonEmpty(dto.name),
            let latitude = dto.latitude, let longitude = dto.longitude,
            let createdAt = dto.createdAt.flatMap({ try? Date($0, strategy: .iso8601) })
        else { return nil }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else { return nil }
        return SavedPlace(
            id: SavedPlace.ID(id), kind: kind, name: name, address: nonEmpty(dto.address), coordinate: coordinate,
            createdAt: createdAt)
    }

    static func kind(from value: String) -> SavedPlace.Kind? {
        switch value {
        case "home": .home
        case "work": .work
        case "other": .other
        default: nil
        }
    }

    static func value(of kind: SavedPlace.Kind) -> String {
        switch kind {
        case .home: "home"
        case .work: "work"
        case .other: "other"
        }
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }
}
