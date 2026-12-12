import Foundation
import Networking
import OnsarjDomain

/// Kullanıcının garajı ve sürüş profilleri, backend'den (`/me/vehicles`). Misafir oturumu da kendi garajını tutar.
///
/// Her yazma isteği aracın güncel halini döner (silme hariç); yanıt `VehicleMapper` ile eşlenir. Hatalar
/// `VehicleErrorMapper` ile `VehicleRepositoryError`'a çevrilir; tanınmayanlar olduğu gibi fırlatılır.
public struct RemoteVehicleRepository: VehicleRepository {
    private let client: APIClient
    private let acceptsFileImageURLs: Bool

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.init(client: client, acceptsFileImageURLs: false)
    }

    #if DEBUG
    /// Fixture kipi (`-onsarjBackend fixture`): fixture backend'in görselleri yerel dosyadır (`file://`).
    public init(fixtureClient client: APIClient) {
        self.init(client: client, acceptsFileImageURLs: true)
    }
    #endif

    private init(client: APIClient, acceptsFileImageURLs: Bool) {
        self.client = client
        self.acceptsFileImageURLs = acceptsFileImageURLs
    }

    public func vehicles() async throws -> [Vehicle] {
        let list = try await send(VehicleRequests.vehicles, notFound: .vehicleNotFound)
        return try VehicleMapper.vehicles(from: list, acceptsFileImageURLs: acceptsFileImageURLs)
    }

    public func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle {
        try await vehicle(try VehicleRequests.updateVehicle(id, UserVehicleUpdateDTO(update: update)))
    }

    public func deleteVehicle(_ id: Vehicle.ID) async throws {
        _ = try await send(VehicleRequests.deleteVehicle(id), notFound: .vehicleNotFound)
    }

    public func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle {
        try await vehicle(try VehicleRequests.addVehicle(variantID), notFound: .variantNotFound)
    }

    public func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle {
        try await vehicle(try VehicleRequests.updateVehicle(id, .makeDefault))
    }

    public func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        guard let profileID = draft.id else {
            return try await vehicle(try VehicleRequests.addProfile(draft, to: vehicleID))
        }
        return try await vehicle(
            try VehicleRequests.updateProfile(profileID, draft, of: vehicleID), notFound: .profileNotFound)
    }

    public func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        try await vehicle(VehicleRequests.deleteProfile(id, of: vehicleID), notFound: .profileNotFound)
    }

    public func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        try await vehicle(try VehicleRequests.updateVehicle(vehicleID, UserVehicleUpdateDTO(activeProfileID: id)))
    }

    /// Aracın güncel halini dönen istek.
    private func vehicle(
        _ request: APIRequest<UserVehicleDTO>,
        notFound: VehicleRepositoryError = .vehicleNotFound
    ) async throws -> Vehicle {
        let dto = try await send(request, notFound: notFound)
        return try VehicleMapper.vehicle(from: dto, acceptsFileImageURLs: acceptsFileImageURLs)
    }

    private func send<Response>(
        _ request: APIRequest<Response>,
        notFound: VehicleRepositoryError
    ) async throws -> Response {
        do {
            return try await client.send(request)
        } catch {
            throw VehicleErrorMapper.map(error, notFound: notFound)
        }
    }
}
