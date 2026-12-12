#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import os

/// Araç kataloğu, garaj ve sürüş profili uç noktalarının Debug fixture'ı (K-23, K-26): bellekte bir backend gibi
/// davranır. Yanıtlar sözleşmedeki şemalardır (`VehicleBrand`, `VehicleModel`, `VehicleVariant`, `UserVehicle`,
/// `Error`); istekler sözleşmedeki kurallarla doğrulanır. Yalnızca `-onsarjBackend fixture` kipinde (UI testleri)
/// `FixtureTransport` üzerinden kullanılır; gerçek depo ve eşleme kodu böylece testlerde de çalışır.
///
/// - Garaj tektir ve oturumdan bağımsızdır (fixture'da kullanıcı ayrımı yoktur); uygulama yeniden açılınca başa döner.
/// - Kapasite backend'deki gibi **sağlık uygulanmış** döner: varyantın kapasitesi × sağlık, bir ondalık.
/// - Silinen araç varsayılansa **en eski** kalan araç varsayılan olur. Yeni araç `is_default: true` ile gelirse
///   (ya da garajdaki ilk araçsa) varsayılan olur.
/// - Sınırlar sözleşmedekiler: en çok `maxVehicles` araç (`409 garage_full`), araç başına en çok `maxProfiles` profil
///   (`409 profiles_full`).
public final class FixtureVehicleBackend: Sendable {
    /// Sözleşmedeki sınırlar ("En çok 10 araç", "En çok 10 profil").
    static let maxVehicles = 10
    static let maxProfiles = 10

    struct State {
        var vehicles: [UserVehicleDTO]
        /// Araç kimliği → varyantın (sağlıksız) kapasitesi; yanıttaki kapasite bundan hesaplanır.
        var nominalCapacity: [String: Double]
    }

    let scenario: FixtureScenario
    let state: OSAllocatedUnfairLock<State>
    let catalog: FixtureVehicleCatalogTables

    /// - Parameters:
    ///   - scenario: Kartın hali (`-onsarjFixtureScenario`).
    ///   - imageURL: Fixture aracının görseli (yerel dosya); `noImage` senaryosunda kullanılmaz.
    public init(scenario: FixtureScenario, imageURL: URL?) {
        self.scenario = scenario
        // Gömülü JSON derleme zamanında sabittir; çözülemezse fixture'ın kendisi bozuktur.
        // swiftlint:disable:next force_try
        catalog = try! FixtureVehicleCatalogTables.decode()
        var initial = State(vehicles: [], nominalCapacity: [:])
        if scenario != .noVehicles {
            // swiftlint:disable:next force_try
            var vehicle = try! JSONDecoder().decode(UserVehicleDTO.self, from: Data(Self.initialVehicleJSON.utf8))
            vehicle.imageURL = scenario == .noImage ? nil : imageURL?.absoluteString
            initial.nominalCapacity[vehicle.id ?? ""] = Self.initialNominalCapacity
            initial.vehicles = [Self.withDerivedValues(vehicle, nominal: Self.initialNominalCapacity)]
        }
        state = OSAllocatedUnfairLock(initialState: initial)
    }

    public var routes: [FixtureTransport.Route] {
        catalogRoutes + [
            .init(.get, "/me/vehicles") { self.authorized($0) { _ in self.listVehicles() } },
            .init(.post, "/me/vehicles") { self.authorized($0) { self.addVehicle($0) } },
            .init(.get, "/me/vehicles/{id}") { self.authorized($0) { self.getVehicle($0) } },
            .init(.patch, "/me/vehicles/{id}") { self.authorized($0) { self.updateVehicle($0) } },
            .init(.delete, "/me/vehicles/{id}") { self.authorized($0) { self.deleteVehicle($0) } },
            .init(.post, "/me/vehicles/{id}/driving-profiles") { self.authorized($0) { self.addProfile($0) } },
            .init(.put, "/me/vehicles/{id}/driving-profiles/{profileId}") {
                self.authorized($0) { self.updateProfile($0) }
            },
            .init(.delete, "/me/vehicles/{id}/driving-profiles/{profileId}") {
                self.authorized($0) { self.deleteProfile($0) }
            },
        ]
    }

    // MARK: - Garaj

    private func listVehicles() -> FixtureTransport.Response {
        guard scenario != .failure else { return .error(503, code: "service_unavailable") }
        return Self.encoded(200, UserVehicleListDTO(vehicles: state.withLock(\.vehicles)))
    }

    private func getVehicle(_ request: URLRequest) -> FixtureTransport.Response {
        let id = Self.segment(2, of: request)
        guard let vehicle = state.withLock({ $0.vehicles.first { $0.id == id } }) else { return Self.notFound }
        return Self.encoded(200, vehicle)
    }

    private func addVehicle(_ request: URLRequest) -> FixtureTransport.Response {
        guard let body = Self.decoded(UserVehicleCreateDTO.self, from: request) else {
            return Self.invalid(["variant_id": "zorunlu"])
        }
        guard let variant = catalog.variants.first(where: { $0.id == body.variantID }) else {
            return Self.invalid(["variant_id": "katalogda yok"])
        }
        guard VehiclePaint.isValidHex(body.colorHex) else { return Self.invalid(["color_hex": "#RRGGBB"]) }
        return state.withLock { state in
            guard state.vehicles.count < Self.maxVehicles else { return .error(409, code: "garage_full") }
            let vehicle = Self.vehicle(from: variant, colorHex: body.colorHex)
            let id = vehicle.id ?? ""
            state.nominalCapacity[id] = variant.batteryCapacityKwh ?? 0
            state.vehicles.append(vehicle)
            if body.isDefault || state.vehicles.count == 1 { Self.makeDefault(id, in: &state) }
            return Self.encoded(201, state.vehicles[state.vehicles.count - 1])
        }
    }

    private func updateVehicle(_ request: URLRequest) -> FixtureTransport.Response {
        let id = Self.segment(2, of: request)
        guard let body = Self.decoded(UserVehicleUpdateDTO.self, from: request) else { return Self.invalid([:]) }
        if let problems = Self.problems(in: body) { return Self.invalid(problems) }
        return mutateVehicle(id) { vehicle, state in
            if let profileID = body.activeProfileID {
                guard vehicle.drivingProfiles?.contains(where: { $0.id == profileID }) == true else {
                    return Self.invalid(["active_profile_id": "aracın profili değil"])
                }
                vehicle.activeProfileID = profileID
            }
            if let nickname = body.nickname {
                let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                vehicle.nickname = trimmed.isEmpty ? nil : trimmed
            }
            if let colorHex = body.colorHex { vehicle.colorHex = colorHex.uppercased() }
            if let health = body.batteryHealthPercent { vehicle.batteryHealthPercent = health }
            if body.isDefault == true, let id = vehicle.id { Self.makeDefault(id, in: &state, current: &vehicle) }
            return nil
        }
    }

    private func deleteVehicle(_ request: URLRequest) -> FixtureTransport.Response {
        let id = Self.segment(2, of: request)
        return state.withLock { state in
            guard let index = state.vehicles.firstIndex(where: { $0.id == id }) else { return Self.notFound }
            let removed = state.vehicles.remove(at: index)
            state.nominalCapacity[id] = nil
            if removed.isDefault == true, let oldest = state.vehicles.first?.id {
                Self.makeDefault(oldest, in: &state)
            }
            return FixtureTransport.Response(status: 204, body: Data())
        }
    }

    /// Aracı bulur, değiştirir ve güncel halini (türetilen değerler yeniden hesaplanmış) döner. Değiştirici bir hata
    /// yanıtı dönerse araç değişmez.
    func mutateVehicle(
        _ id: String,
        _ change: (inout UserVehicleDTO, inout State) -> FixtureTransport.Response?
    ) -> FixtureTransport.Response {
        // Değiştirici çağıranın senkron kapanışıdır, kilidin dışına kaçmaz.
        state.withLockUnchecked { state in
            guard let index = state.vehicles.firstIndex(where: { $0.id == id }) else { return Self.notFound }
            var vehicle = state.vehicles[index]
            if let failure = change(&vehicle, &state) { return failure }
            vehicle = Self.withDerivedValues(vehicle, nominal: state.nominalCapacity[id] ?? 0)
            state.vehicles[index] = vehicle
            return Self.encoded(200, vehicle)
        }
    }

    /// Aracı varsayılan yapar, diğerlerini varsayılan olmaktan çıkarır.
    private static func makeDefault(_ id: String, in state: inout State) {
        for index in state.vehicles.indices {
            state.vehicles[index].isDefault = state.vehicles[index].id == id
        }
    }

    /// Değiştirilmekte olan araç listeye henüz yazılmadığı için ayrıca işaretlenir.
    private static func makeDefault(_ id: String, in state: inout State, current: inout UserVehicleDTO) {
        makeDefault(id, in: &state)
        current.isDefault = true
    }

    /// `UserVehicleUpdate` kuralları; geçerliyse `nil`.
    private static func problems(in body: UserVehicleUpdateDTO) -> [String: String]? {
        var problems: [String: String] = [:]
        if let nickname = body.nickname, nickname.count > nicknameMaxLength { problems["nickname"] = "en çok 40" }
        if let colorHex = body.colorHex, !VehiclePaint.isValidHex(colorHex) { problems["color_hex"] = "#RRGGBB" }
        if let health = body.batteryHealthPercent, !Vehicle.batteryHealthRange.contains(health) {
            problems["battery_health_percent"] = "50–100"
        }
        if body.isDefault == false { problems["is_default"] = "yalnızca true" }
        return problems.isEmpty ? nil : problems
    }

    /// Sözleşmedeki `nickname` üst sınırı (`maxLength: 40`).
    private static let nicknameMaxLength = 40
}
#endif
