import Foundation
import Networking
import OnsarjDomain

/// Araç kataloğu, garaj ve sürüş profili uç noktaları (`Docs/Backend/onsarj-api.json`, "Araçlar").
///
/// Katalog `security: []` (token'sız); garaj ve profiller misafir token'ını da kabul eder. Yoldaki kimlikler tek bir
/// yol bölümü olarak kodlanır.
enum VehicleRequests {
    // MARK: - Katalog

    /// `GET /vehicle-catalog/brands` → `200 { brands }`, ada göre sıralı.
    static let brands = APIRequest<VehicleBrandListDTO>(
        method: .get, path: "/vehicle-catalog/brands", requiresAuthorization: false)

    /// `GET /vehicle-catalog/brands/{brand}/models` → `200 { models }`.
    static func models(of brandID: VehicleBrand.ID) -> APIRequest<VehicleModelListDTO> {
        APIRequest(
            method: .get, path: "/vehicle-catalog/brands/\(segment(brandID.rawValue))/models",
            requiresAuthorization: false)
    }

    /// `GET /vehicle-catalog/brands/{brand}/models/{model}/variants` → `200 { variants }`, yeni model yılından eskiye.
    static func variants(of model: VehicleModel) -> APIRequest<VehicleVariantListDTO> {
        let path =
            "/vehicle-catalog/brands/\(segment(model.brandID.rawValue))/models/\(segment(model.id.rawValue))/variants"
        return APIRequest(method: .get, path: path, requiresAuthorization: false)
    }

    // MARK: - Garaj

    /// `GET /me/vehicles` → `200 { vehicles }`, eklenme sırasıyla.
    static let vehicles = APIRequest<UserVehicleListDTO>(method: .get, path: "/me/vehicles")

    /// `POST /me/vehicles` → `201 UserVehicle`; garaj doluysa `409 garage_full`.
    static func addVehicle(_ variantID: VehicleVariant.ID) throws -> APIRequest<UserVehicleDTO> {
        try APIRequest(method: .post, path: "/me/vehicles", jsonBody: UserVehicleCreateDTO(variantID: variantID))
    }

    /// `PATCH /me/vehicles/{id}` → `200 UserVehicle`.
    static func updateVehicle(_ id: Vehicle.ID, _ body: UserVehicleUpdateDTO) throws -> APIRequest<UserVehicleDTO> {
        try APIRequest(method: .patch, path: vehiclePath(id), jsonBody: body)
    }

    /// `DELETE /me/vehicles/{id}` → `204`. Silinen araç varsayılansa en eski kalan araç varsayılan olur.
    static func deleteVehicle(_ id: Vehicle.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .delete, path: vehiclePath(id))
    }

    // MARK: - Sürüş profilleri

    /// `POST /me/vehicles/{id}/driving-profiles` → `201 UserVehicle`.
    static func addProfile(_ draft: DrivingProfileDraft, to id: Vehicle.ID) throws -> APIRequest<UserVehicleDTO> {
        try APIRequest(
            method: .post, path: vehiclePath(id) + "/driving-profiles", jsonBody: DrivingProfileInputDTO(draft: draft))
    }

    /// `PUT /me/vehicles/{id}/driving-profiles/{profileId}` → `200 UserVehicle`.
    static func updateProfile(
        _ profileID: DrivingProfile.ID,
        _ draft: DrivingProfileDraft,
        of id: Vehicle.ID
    ) throws -> APIRequest<UserVehicleDTO> {
        try APIRequest(
            method: .put, path: profilePath(profileID, of: id), jsonBody: DrivingProfileInputDTO(draft: draft))
    }

    /// `DELETE /me/vehicles/{id}/driving-profiles/{profileId}` → `200 UserVehicle`.
    static func deleteProfile(_ profileID: DrivingProfile.ID, of id: Vehicle.ID) -> APIRequest<UserVehicleDTO> {
        APIRequest(method: .delete, path: profilePath(profileID, of: id))
    }

    // MARK: - Yol

    private static func vehiclePath(_ id: Vehicle.ID) -> String {
        "/me/vehicles/\(segment(id.rawValue))"
    }

    private static func profilePath(_ profileID: DrivingProfile.ID, of id: Vehicle.ID) -> String {
        vehiclePath(id) + "/driving-profiles/\(segment(profileID.rawValue))"
    }

    /// Değeri tek bir yol bölümü olarak kodlar; içindeki "/" de kodlanır.
    private static func segment(_ value: String) -> String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove("/")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
