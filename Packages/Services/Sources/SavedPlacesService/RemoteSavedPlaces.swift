import Networking
import OnsarjCore
import OnsarjDomain

/// Kayıtlı yerler, backend'den (`/me/saved-places`; API-7c). Hata eşlemesi: `409 saved_places_full` → `listFull`;
/// `404` → `notFound`; `422` → `invalidName`; `403 registration_required` → `registrationRequired`; bağlantı
/// sorunu → `offline`; diğerleri `unavailable`.
public struct RemoteSavedPlaces: SavedPlaces {
    static let listFullCode = APIErrorCode(rawValue: "saved_places_full")

    private let client: APIClient
    private let log = Log(.places)

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func savedPlaces() async throws -> [SavedPlace] {
        SavedPlaceMapper.places(from: try await send(SavedPlaceRequests.list()))
    }

    public func save(
        _ kind: SavedPlace.Kind, name: String, address: String?, coordinate: GeoCoordinate
    ) async throws -> SavedPlace {
        guard let name = SavedPlace.validName(name) else { throw SavedPlaceError.invalidName }
        let body = SavedPlaceCreateDTO(
            kind: SavedPlaceMapper.value(of: kind), name: name, address: SavedPlace.storedAddress(address),
            longitude: coordinate.longitude, latitude: coordinate.latitude)
        return try mapped(await send(try SavedPlaceRequests.save(body)))
    }

    public func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace {
        guard let name = SavedPlace.validName(name) else { throw SavedPlaceError.invalidName }
        return try mapped(await send(try SavedPlaceRequests.rename(id, to: name)))
    }

    public func delete(_ id: SavedPlace.ID) async throws {
        _ = try await send(SavedPlaceRequests.delete(id))
    }

    private func mapped(_ dto: SavedPlaceDTO) throws -> SavedPlace {
        guard let place = SavedPlaceMapper.place(from: dto) else { throw SavedPlaceError.unavailable }
        return place
    }

    private func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            log.notice("Kayıtlı yer isteği başarısız: \(error.logSummary)")
            throw Self.mapped(error)
        }
    }

    static func mapped(_ error: APIError) -> SavedPlaceError {
        if error.isConnectionProblem { return .offline }
        guard case .server(let server) = error else { return .unavailable }
        switch (server.httpStatus, server.code) {
        case (409, listFullCode): return .listFull
        case (403, .registrationRequired): return .registrationRequired
        case (404, _): return .notFound
        case (422, _): return .invalidName
        default: return .unavailable
        }
    }
}
