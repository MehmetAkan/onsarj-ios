import Foundation
import MapEngine
import Observation
import OnsarjDomain

/// Plan sonucunun durumu: plan isteği, alternatifler, seçili alternatif ve haritaya verilecek plan.
///
/// **İstek:** sayfa göründüğünde `request(_:)` taslak ve plan seçenekleriyle çağrılır. Aynı taslak ve seçeneklerle
/// ikinci kez çağrılırsa (sayfaya geri dönüldü, seçenek değişmedi) istek atılmaz; hata halindeyken atılır.
/// Seçenekler değişince (plan seçenekleri sayfası kapanıp sonuç yeniden göründüğünde) bir kez yeniden istenir;
/// art arda değişiklikler tek isteğe düşer. Yeni istek süren isteği iptal eder.
///
/// **Araç:** etkin araç ve etkin sürüş profili depodan, başlangıç yüzdesi ana sayfadaki araç kartının kaydından
/// (yoksa kartın varsayılanı) okunur. Araç yoksa plan istenmez, ekran "Araç ekle" gösterir.
///
/// **Seçim:** ilk alternatif seçili gelir. Kartı kaydırmak da haritadaki çizgiye dokunmak da aynı `selectedID`'yi
/// değiştirir; harita ve kartlar ondan çizilir.
@MainActor
@Observable
final class PlanResultModel {
    enum State: Equatable {
        case loading
        case loaded([RoutePlan])
        case failed(Failure)
    }

    enum Failure: Error, Equatable {
        /// Mevcut şarj durumuyla hedefe ulaşılamıyor; plan seçenekleri önerilir.
        case unreachable
        /// Etkin araç yok; "Araç ekle" önerilir.
        case noVehicle
        /// Diğer hatalar; tekrar denenir.
        case other
    }

    /// Planı belirleyen girdiler; değişmedikçe istek tekrarlanmaz.
    struct Input: Equatable {
        let draft: RouteDraft
        let preferences: RoutePreferences
    }

    private(set) var state = State.loading
    /// Seçili alternatif; ekran kaydırmayla bağlanır.
    var selectedID: RoutePlan.ID?

    @ObservationIgnored private let planner: any RoutePlanning
    @ObservationIgnored private let vehicleRepository: any VehicleRepository
    @ObservationIgnored private let batteryStore: any BatteryLevelStoring
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var requested: Input?
    @ObservationIgnored private var lastLocation: GeoCoordinate?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(
        planner: any RoutePlanning,
        vehicleRepository: any VehicleRepository,
        batteryStore: any BatteryLevelStoring,
        now: @escaping () -> Date = Date.init
    ) {
        self.planner = planner
        self.vehicleRepository = vehicleRepository
        self.batteryStore = batteryStore
        self.now = now
    }

    var plans: [RoutePlan] {
        if case .loaded(let plans) = state { return plans }
        return []
    }

    var selectedPlan: RoutePlan? {
        plans.first { $0.id == selectedID } ?? plans.first
    }

    var selectedIndex: Int {
        plans.firstIndex { $0.id == selectedPlan?.id } ?? 0
    }

    /// Girdiler son istekten farklıysa veya son istek başarısız olduysa planı ister.
    func request(_ input: Input, currentLocation: GeoCoordinate?) {
        lastLocation = currentLocation
        if input == requested, !isFailed { return }
        start(input)
    }

    var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }

    /// "Tekrar dene": son girdilerle yeniden ister.
    func retry() {
        guard let requested else { return }
        start(requested)
    }

    /// Haritada bir alternatife dokunuldu veya kart kaydırıldı.
    func select(_ id: RoutePlan.ID) {
        guard plans.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    /// Sayfa kapandı (Hedefler'e dönüldü): süren istek iptal edilir; sonuç ve girdiler kalır, aynı taslakla geri
    /// gelinirse yeniden istenmez.
    func cancel() {
        guard task != nil, state == .loading else { return }
        task?.cancel()
        task = nil
        requested = nil
    }

    private func start(_ input: Input) {
        task?.cancel()
        requested = input
        state = .loading
        selectedID = nil
        let location = lastLocation
        task = Task { [weak self] in
            guard let self else { return }
            let result = await self.fetch(input, currentLocation: location)
            guard !Task.isCancelled else { return }
            self.apply(result)
        }
    }

    private func apply(_ result: Result<[RoutePlan], Failure>) {
        switch result {
        case .success(let plans):
            selectedID = plans.first?.id
            state = .loaded(plans)
        case .failure(let failure):
            state = .failed(failure)
        }
    }

    private func fetch(_ input: Input, currentLocation: GeoCoordinate?) async -> Result<[RoutePlan], Failure> {
        guard let vehicles = try? await vehicleRepository.vehicles() else { return .failure(.other) }
        guard let vehicle = Vehicle.activeVehicle(in: vehicles) else { return .failure(.noVehicle) }
        let battery = await batteryStore.storedLevel(for: vehicle.id)?.level ?? .initial
        let request = RoutePlanRequest(
            draft: input.draft, currentLocation: currentLocation, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: battery, preferences: input.preferences,
            departureTime: now())
        do {
            let plans = try await planner.plan(request)
            return plans.isEmpty ? .failure(.other) : .success(plans)
        } catch RoutePlanError.unreachable {
            return .failure(.unreachable)
        } catch {
            return .failure(.other)
        }
    }
}
