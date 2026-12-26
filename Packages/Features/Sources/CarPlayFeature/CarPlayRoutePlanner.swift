import Foundation
import OnsarjDomain

/// Araçtan plan isteği: telefondaki plan sonucu gibi etkin araç, cihazda saklanan batarya ve kullanıcının
/// tercihleriyle (`POST /plans`). Açılış listesi (Son ve Kayıtlı planlar) ve Ev, İş, kayıtlı yerler (5b) aynı
/// planlayıcıyı kullanır.
///
/// Batarya değeri yoksa ya da `batteryFreshness`'tan eskiyse sürücüye sorulur; seçilen değer cihazda saklanır,
/// telefonda da son değer olur.
public struct CarPlayRoutePlanner: Sendable {
    /// Batarya değerinin durumu.
    public enum Battery: Equatable, Sendable {
        /// Güncel değer var; plan hemen istenir.
        case ready(BatteryLevel)
        /// Değer yok ya da eski; sürücüye sorulur. `suggested` son bilinen değerdir.
        case ask(suggested: Int?)
        /// Etkin araç yok.
        case noVehicle
    }

    /// Saklanan batarya değerinin geçerli sayıldığı süre.
    public static let batteryFreshness: TimeInterval = 6 * 60 * 60

    private let vehicles: any VehicleRepository
    private let batteryStore: any BatteryLevelStoring
    private let preferences: any RoutePreferencesStoring
    private let planning: any RoutePlanning
    private let currentLocation: @MainActor @Sendable () async -> GeoCoordinate?
    private let now: @Sendable () -> Date

    /// - Parameter currentLocation: Kullanıcının o anki konumu; plan "Benim konumum"dan başlıyorsa gerekir.
    public init(
        vehicles: any VehicleRepository,
        batteryStore: any BatteryLevelStoring,
        preferences: any RoutePreferencesStoring,
        planning: any RoutePlanning,
        currentLocation: @escaping @MainActor @Sendable () async -> GeoCoordinate?,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.vehicles = vehicles
        self.batteryStore = batteryStore
        self.preferences = preferences
        self.planning = planning
        self.currentLocation = currentLocation
        self.now = now
    }

    /// Plan için batarya değeri hazır mı.
    public func battery() async -> Battery {
        guard let vehicle = await activeVehicle() else { return .noVehicle }
        guard let stored = await batteryStore.storedLevel(for: vehicle.id) else { return .ask(suggested: nil) }
        let age = now().timeIntervalSince(stored.recordedAt)
        return age <= Self.batteryFreshness ? .ready(stored.level) : .ask(suggested: stored.level.percent)
    }

    /// Sürücünün seçtiği değer etkin aracın son değeri olarak saklanır.
    public func remember(_ level: BatteryLevel) async {
        guard let vehicle = await activeVehicle() else { return }
        await batteryStore.save(level, for: vehicle.id, at: now())
    }

    /// Planlar (en çok üç; ilki önerilen). Sunucuda süresi dolan plan bir kez yeniden istenir (telefondaki gibi).
    public func plan(
        _ draft: RouteDraft, savedPlanID: SavedPlan.ID?, battery: BatteryLevel
    ) async -> Result<[RoutePlan], CarPlayPlanFailure> {
        guard let vehicle = await activeVehicle() else { return .failure(.noVehicle) }
        let request = RoutePlanRequest(
            draft: draft, currentLocation: await currentLocation(), vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: battery,
            preferences: (try? await preferences.load()) ?? .default, departureTime: now(), savedPlanID: savedPlanID)
        do {
            let plans: [RoutePlan]
            do {
                plans = try await planning.plan(request) { _ in }
            } catch RoutePlanError.expired {
                plans = try await planning.plan(request) { _ in }
            }
            return plans.isEmpty ? .failure(.failed(retryable: true)) : .success(plans)
        } catch let error as RoutePlanError {
            return .failure(CarPlayPlanFailure(error))
        } catch {
            return .failure(.failed(retryable: true))
        }
    }

    private func activeVehicle() async -> Vehicle? {
        guard let list = try? await vehicles.vehicles() else { return nil }
        return Vehicle.activeVehicle(in: list)
    }
}

/// Araçtan istenen planın alınamama nedeni; telefondaki plan sonucunun metinleriyle gösterilir.
public enum CarPlayPlanFailure: Error, Equatable, Sendable {
    case noVehicle
    case unreachable
    case noRoute
    case offline
    case rateLimited
    case failed(retryable: Bool)

    init(_ error: RoutePlanError) {
        switch error {
        case .unreachable: self = .unreachable
        case .noRoute: self = .noRoute
        case .offline: self = .offline
        case .rateLimited: self = .rateLimited
        case .failed(let retryable): self = .failed(retryable: retryable)
        case .unavailable, .expired, .batteryRequired: self = .failed(retryable: false)
        }
    }

    /// Aynı istek yeniden denenebilir mi ("Tekrar dene" gösterilir).
    public var isRetryable: Bool {
        switch self {
        case .offline, .rateLimited: true
        case .failed(let retryable): retryable
        case .noVehicle, .unreachable, .noRoute: false
        }
    }
}
