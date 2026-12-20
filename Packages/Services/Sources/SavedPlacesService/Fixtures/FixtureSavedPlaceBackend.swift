// Geçici veri (K-23, K-26): backend hazır olana kadar kayıtlı yer uç noktaları bu sunucudan gelir; backend
// bağlanınca dosya silinir.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Kayıtlı yer uç noktalarının bellekteki sunucusu (`/me/saved-places`). Backend gibi doğrular: ad 1–80, adres en çok
/// 300 karakter, geçerli koordinat ve bilinen tür (`422`); en çok `limit` kayıt (`409 saved_places_full`); bilinmeyen
/// kayıt `404`. Ev ve iş tekildir: yenisi eskisinin yerini alır ve sınıra takılmaz. Liste önce ev ve iş, sonra eklenme
/// sırasıyla diğerleri.
public actor FixtureSavedPlaceBackend {
    /// Backend'in kayıt sınırı.
    static let defaultLimit = 50

    private let limit: Int
    private let now: @Sendable () -> Date
    private var places: [SavedPlaceDTO] = []
    private var count = 0

    public init() {
        self.init(limit: Self.defaultLimit, now: Date.init)
    }

    init(limit: Int, now: @escaping @Sendable () -> Date) {
        self.limit = limit
        self.now = now
    }

    public nonisolated var routes: [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.get, SavedPlaceRequests.listPath) { _ in await self.list() },
            FixtureTransport.Route(.post, SavedPlaceRequests.listPath) { await self.save($0) },
            FixtureTransport.Route(.patch, SavedPlaceRequests.itemPath) { await self.rename($0) },
            FixtureTransport.Route(.delete, SavedPlaceRequests.itemPath) { await self.delete($0) },
        ]
    }

    private func list() -> FixtureTransport.Response {
        let order = ["home", "work"]
        let fixed = order.compactMap { kind in places.first { $0.kind == kind } }
        let others = places.filter { !order.contains($0.kind ?? "") }
        return Self.encoded(200, SavedPlaceListDTO(places: fixed + others))
    }

    private func save(_ request: URLRequest) -> FixtureTransport.Response {
        guard let dto = Self.decoded(SavedPlaceCreateDTO.self, request), Self.isValid(dto) else {
            return .error(422, code: "validation_failed")
        }
        let isUnique = dto.kind != "other"
        guard isUnique || places.count < limit else { return .error(409, code: "saved_places_full") }
        if isUnique { places.removeAll { $0.kind == dto.kind } }
        count += 1
        let saved = SavedPlaceDTO(
            id: "place_\(count)", kind: dto.kind, name: dto.name, address: dto.address, longitude: dto.longitude,
            latitude: dto.latitude, createdAt: now().formatted(.iso8601))
        places.append(saved)
        return Self.encoded(201, saved)
    }

    private func rename(_ request: URLRequest) -> FixtureTransport.Response {
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        guard let dto = Self.decoded(SavedPlaceRenameDTO.self, request), Self.isValidName(dto.name) else {
            return .error(422, code: "validation_failed")
        }
        let old = places[index]
        places[index] = SavedPlaceDTO(
            id: old.id, kind: old.kind, name: dto.name, address: old.address, longitude: old.longitude,
            latitude: old.latitude, createdAt: old.createdAt)
        return Self.encoded(200, places[index])
    }

    private func delete(_ request: URLRequest) -> FixtureTransport.Response {
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        places.remove(at: index)
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func index(of request: URLRequest) -> Int? {
        let segments = FixtureTransport.pathSegments(of: request)
        guard segments.count > 2 else { return nil }
        return places.firstIndex { $0.id == segments[2] }
    }

    private static func isValid(_ dto: SavedPlaceCreateDTO) -> Bool {
        SavedPlaceMapper.kind(from: dto.kind) != nil && isValidName(dto.name)
            && (dto.address?.count ?? 0) <= SavedPlace.maximumAddressLength
            && GeoCoordinate(latitude: dto.latitude, longitude: dto.longitude).isValid
    }

    private static func isValidName(_ name: String) -> Bool {
        (1...SavedPlace.maximumNameLength).contains(name.count)
    }

    private static func decoded<T: Decodable>(_ type: T.Type, _ request: URLRequest) -> T? {
        request.httpBody.flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private static func encoded(_ status: Int, _ value: some Encodable) -> FixtureTransport.Response {
        FixtureTransport.Response(status: status, body: (try? JSONEncoder().encode(value)) ?? Data())
    }
}
#endif
