#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Sürüş profili uç noktaları; hepsi aracın güncel halini döner.
extension FixtureVehicleBackend {
    /// Sözleşmedeki `DrivingProfileInput` alanları (`error.fields` anahtarları).
    private enum InputField {
        static let name = "name"
        static let consumption = "consumption_kwh_per_100km"
        static let maxSpeed = "max_speed_kmh"
    }

    /// `POST /me/vehicles/{id}/driving-profiles`
    func addProfile(_ request: URLRequest) -> FixtureTransport.Response {
        guard let body = Self.decoded(DrivingProfileInputDTO.self, from: request) else {
            return Self.invalid([InputField.name: "zorunlu"])
        }
        return mutateVehicle(Self.segment(2, of: request)) { vehicle, _ in
            let profiles = vehicle.drivingProfiles ?? []
            guard profiles.count < Self.maxProfiles else { return .error(409, code: "profiles_full") }
            if let failure = Self.validate(body, editing: nil, among: profiles) { return failure }
            let profile = DrivingProfileDTO(
                id: UUID().uuidString.lowercased(), name: Self.trimmed(body.name),
                consumptionKwhPer100Km: body.consumptionKwhPer100Km, maxSpeedKmh: body.maxSpeedKmh, isStandard: false)
            vehicle.drivingProfiles = profiles + [profile]
            return nil
        }
    }

    /// `PUT /me/vehicles/{id}/driving-profiles/{profileId}`: standart profilin adı değiştirilemez.
    func updateProfile(_ request: URLRequest) -> FixtureTransport.Response {
        guard let body = Self.decoded(DrivingProfileInputDTO.self, from: request) else { return Self.invalid([:]) }
        let profileID = Self.segment(4, of: request)
        return mutateVehicle(Self.segment(2, of: request)) { vehicle, _ in
            let profiles = vehicle.drivingProfiles ?? []
            guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return Self.notFound }
            if profiles[index].isStandard == true, profiles[index].name != Self.trimmed(body.name) {
                return Self.invalid([InputField.name: "standart profilin adı değişmez"])
            }
            if let failure = Self.validate(body, editing: profileID, among: profiles) { return failure }
            vehicle.drivingProfiles?[index].name = Self.trimmed(body.name)
            vehicle.drivingProfiles?[index].consumptionKwhPer100Km = body.consumptionKwhPer100Km
            vehicle.drivingProfiles?[index].maxSpeedKmh = body.maxSpeedKmh
            return nil
        }
    }

    /// `DELETE /me/vehicles/{id}/driving-profiles/{profileId}`: etkin profil silinirse standart profil etkin olur.
    func deleteProfile(_ request: URLRequest) -> FixtureTransport.Response {
        let profileID = Self.segment(4, of: request)
        return mutateVehicle(Self.segment(2, of: request)) { vehicle, _ in
            guard let index = vehicle.drivingProfiles?.firstIndex(where: { $0.id == profileID }) else {
                return Self.notFound
            }
            guard vehicle.drivingProfiles?[index].isStandard != true else {
                return .error(409, code: "cannot_delete_standard_profile")
            }
            vehicle.drivingProfiles?.remove(at: index)
            if vehicle.activeProfileID == profileID {
                vehicle.activeProfileID = vehicle.drivingProfiles?.first { $0.isStandard == true }?.id
            }
            return nil
        }
    }

    /// Sınırlar ve ad benzersizliği (büyük/küçük harf ve Türkçe `I/ı` duyarsız) Domain'deki kurallardır.
    private static func validate(
        _ body: DrivingProfileInputDTO,
        editing profileID: String?,
        among dtos: [DrivingProfileDTO]
    ) -> FixtureTransport.Response? {
        let name = trimmed(body.name)
        var problems: [String: String] = [:]
        if name.isEmpty || name.count > DrivingProfile.nameMaxLength { problems[InputField.name] = "1–40" }
        if !DrivingProfile.consumptionRange.contains(body.consumptionKwhPer100Km) {
            problems[InputField.consumption] = "5–50"
        }
        if !DrivingProfile.maxSpeedRange.contains(body.maxSpeedKmh) { problems[InputField.maxSpeed] = "50–250" }
        guard problems.isEmpty else { return invalid(problems) }
        let profiles = dtos.compactMap { dto -> DrivingProfile? in
            guard let id = dto.id, let name = dto.name else { return nil }
            return DrivingProfile(
                id: DrivingProfile.ID(id), name: name, consumptionKwhPer100Km: dto.consumptionKwhPer100Km ?? 0,
                maxSpeedKmh: dto.maxSpeedKmh ?? 0, isStandard: dto.isStandard ?? false)
        }
        let issue = DrivingProfile.nameIssue(name, among: profiles, editing: profileID.map(DrivingProfile.ID.init))
        return issue == .duplicate ? .error(409, code: "duplicate_profile_name") : nil
    }

    private static func trimmed(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
#endif
