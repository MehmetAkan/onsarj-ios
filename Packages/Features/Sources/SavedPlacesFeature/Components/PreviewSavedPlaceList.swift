#if DEBUG
import Foundation
import OnsarjDomain

/// Önizlemelerin kayıtlı yerleri: ev ve bir diğer yer ya da boş liste; işlemler başarılıdır.
struct PreviewSavedPlaceList: SavedPlaces {
    let isEmpty: Bool

    static let samples: [SavedPlace] = [
        SavedPlace(
            id: SavedPlace.ID("home"), kind: .home, name: "Moda Caddesi 12", address: "Kadıköy, İstanbul",
            coordinate: GeoCoordinate(latitude: 40.98, longitude: 29.03), createdAt: createdAt),
        SavedPlace(
            id: SavedPlace.ID("gym"), kind: .other, name: "Spor salonu", address: "Levent, İstanbul",
            coordinate: GeoCoordinate(latitude: 41.08, longitude: 29.01), createdAt: createdAt),
    ]

    /// 9 Aralık 2026.
    private static let createdAt = Date(timeIntervalSince1970: 1_796_817_600)

    func savedPlaces() async throws -> [SavedPlace] {
        isEmpty ? [] : Self.samples
    }

    func save(
        _ kind: SavedPlace.Kind, name: String, address: String?, coordinate: GeoCoordinate
    ) async throws -> SavedPlace {
        throw SavedPlaceError.unavailable
    }

    func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace {
        guard let place = Self.samples.first(where: { $0.id == id }) else { throw SavedPlaceError.notFound }
        return SavedPlace(
            id: place.id, kind: place.kind, name: name, address: place.address, coordinate: place.coordinate,
            createdAt: place.createdAt)
    }

    func delete(_ id: SavedPlace.ID) async throws {}
}
#endif
