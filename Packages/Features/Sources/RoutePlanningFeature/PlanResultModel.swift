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
/// **Bekleme:** hesap sürerken backend'in bildirdiği aşama (`stage`) ekranda adım adım görünür; plan gelince hemen
/// gösterilir, yapay bekleme yoktur.
///
/// **Hatalar:** karayolu yok, bağlantı yok ve istek sınırı ayrı durumlardır (`Failure`). Planın sunucudaki süresi
/// dolduysa (`expired`) kullanıcıya hata göstermeden bir kez yeniden istenir.
///
/// **Uyarılar:** seçili planda sorun anlatan bir uyarı varsa (`PlanWarningNotice`) bir kez bildirilir; başka plana
/// geçilince o planınki de bir kez.
///
/// **Seçim:** ilk alternatif seçili gelir. Kartı kaydırmak da haritadaki çizgiye dokunmak da aynı `selectedID`'yi
/// değiştirir; harita ve kartlar ondan çizilir.
///
/// **Durağı düzenle:** değiştirme ve kaçınma bu yolculuğun kısıtlarına (`constraints`) yazılır ve plan hemen yeniden
/// istenir. Sonuç gelince şeritte değişikliğin özeti (`change`) görünür; şerit açıkken "Geri al" önceki kısıtları ve
/// bellekteki önceki planı geri getirir (yeniden istemeden). "Her zaman" kaçınması tercihlere de yazılır; geri alınca
/// tercihlerden de çıkar. Yeni plan alınamazsa önceki plan ve kısıtlar kalır, şerit bunu söyler. Taslak değişince
/// kısıtlar sıfırlanır.
@MainActor
@Observable
final class PlanResultModel {
    enum State: Equatable {
        case loading
        case loaded([RoutePlan])
        case failed(Failure)
    }

    /// Planı belirleyen girdiler; değişmedikçe istek tekrarlanmaz.
    struct Input: Equatable {
        let draft: RouteDraft
        let preferences: RoutePreferences
        /// Taslak kayıtlı bir plandan geldiyse ve değişmediyse kaydın kimliği (`RoutePlanRequest.savedPlanID`).
        var savedPlanID: SavedPlan.ID?
    }

    private(set) var state = State.loading
    /// Seçili alternatif; ekran kaydırmayla bağlanır.
    var selectedID: RoutePlan.ID?
    /// Bu yolculuğun durak kısıtları.
    private(set) var constraints = RoutePlanConstraints.none
    /// Son düzenlemenin şeritteki özeti; şerit kapanınca `nil`.
    private(set) var change: PlanChange?
    /// Süren hesabın son bildirilen aşaması; hesap başlarken `nil`.
    private(set) var stage: RoutePlanStage?
    /// Gösterilecek plan uyarısı; bildirim kapanınca `nil`.
    private(set) var warning: PlanWarningNotice?

    @ObservationIgnored private let planner: any RoutePlanning
    @ObservationIgnored private let vehicleRepository: any VehicleRepository
    @ObservationIgnored private let batteryStore: any BatteryLevelStoring
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var requested: Input?
    @ObservationIgnored private var lastLocation: GeoCoordinate?
    @ObservationIgnored private var task: Task<Void, Never>?
    /// Gösterilen planları üreten istek; alternatifler bununla istenir.
    @ObservationIgnored private var lastRequest: RoutePlanRequest?
    /// Süren düzenleme; sonucu gelince şerit ve geri alma bundan kurulur.
    @ObservationIgnored private var pendingEdit: PendingEdit?
    /// Şerit açıkken geri alınacak önceki hal.
    @ObservationIgnored private var undoSnapshot: Snapshot?
    /// Girdiler alınamadığında (`inputsUnavailable`) "Tekrar dene"nin yaptığı.
    @ObservationIgnored private var retryInputs: (() -> Void)?
    /// Uyarısı bildirilmiş planlar; her planın uyarısı bir kez gösterilir.
    @ObservationIgnored private var warnedPlans: Set<RoutePlan.ID> = []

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
        if let requested, input.draft != requested.draft {
            constraints = .none
            dismissChange()
        }
        start(input)
    }

    var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }

    /// "Tekrar dene": son girdilerle yeniden ister.
    func retry() {
        if let requested {
            start(requested)
        } else {
            retryInputs?()
        }
    }

    /// Plan girdileri alınamadı (rota tercihleri okunamadı): süren istek iptal edilir, sayfa hata gösterir. "Tekrar
    /// dene" `retry`'ı çağırır; girdiler gelince `request(_:currentLocation:)` planı başlatır.
    func inputsUnavailable(retry: @escaping () -> Void) {
        task?.cancel()
        task = nil
        requested = nil
        retryInputs = retry
        state = .failed(.other)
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

    /// Süren plan isteğinin (düzenleme dahil) bitmesini bekler; istek yoksa hemen döner. Bekleme sırasında yerine
    /// yenisi başlarsa onu da bekler. Testler sabit süre beklemek yerine bunu kullanır: yük altında sabit süre yetmez.
    func waitForPendingRequest() async {
        var waited: Task<Void, Never>?
        while let current = task, current != waited {
            await current.value
            waited = current
        }
    }

    private func start(_ input: Input) {
        task?.cancel()
        retryInputs = nil
        requested = input
        state = .loading
        stage = nil
        selectedID = nil
        let location = lastLocation
        let constraints = constraints
        task = Task { [weak self] in
            guard let self else { return }
            let result = await self.fetch(input, constraints: constraints, currentLocation: location)
            guard !Task.isCancelled else { return }
            self.apply(result)
        }
    }

    private func apply(_ result: Result<Fetched, Failure>) {
        let edit = pendingEdit
        pendingEdit = nil
        switch result {
        case .success(let fetched):
            lastRequest = fetched.request
            state = .loaded(fetched.plans)
            selectedID = edit.flatMap { fetched.plans.first(where: $0.selects)?.id } ?? fetched.plans.first?.id
            if let edit { finish(edit) }
            noticeWarning()
        case .failure(let failure):
            if let edit {
                revert(to: edit.snapshot)
                change = PlanChange(kind: .failed, deltaMinutes: 0)
            } else {
                state = .failed(failure)
            }
        }
    }

    /// Bir istekle gelen planlar ve isteğin kendisi.
    private struct Fetched {
        let plans: [RoutePlan]
        let request: RoutePlanRequest
    }

    private func fetch(
        _ input: Input, constraints: RoutePlanConstraints, currentLocation: GeoCoordinate?
    ) async -> Result<Fetched, Failure> {
        guard let vehicles = try? await vehicleRepository.vehicles() else { return .failure(.other) }
        guard let vehicle = Vehicle.activeVehicle(in: vehicles) else { return .failure(.noVehicle) }
        let battery = await batteryStore.storedLevel(for: vehicle.id)?.level ?? .initial
        let request = RoutePlanRequest(
            draft: input.draft, currentLocation: currentLocation, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: battery, preferences: input.preferences,
            constraints: constraints, departureTime: now(), savedPlanID: input.savedPlanID)
        let onStage: @Sendable (RoutePlanStage) async -> Void = { [weak self] stage in
            guard !Task.isCancelled else { return }
            await self?.advance(to: stage)
        }
        do {
            let plans: [RoutePlan]
            do {
                plans = try await planner.plan(request, onStage: onStage)
            } catch RoutePlanError.expired {
                plans = try await planner.plan(request, onStage: onStage)
            }
            return plans.isEmpty ? .failure(.other) : .success(Fetched(plans: plans, request: request))
        } catch let error as RoutePlanError {
            return .failure(Failure(error, pointCount: input.draft.points.count))
        } catch {
            return .failure(.other)
        }
    }

    private func advance(to stage: RoutePlanStage) {
        guard state == .loading else { return }
        self.stage = stage
    }

    // MARK: - Durağı düzenle

    /// Seçili planın `index`'teki şarj durağının alternatifleri; planı üreten istekle istenir.
    func alternatives(forStopAt index: Int) async throws -> [StopAlternative] {
        guard let plan = selectedPlan, let lastRequest else { throw RoutePlanError.unavailable }
        return try await planner.alternatives(for: index, in: plan, request: lastRequest)
    }

    /// Seçili planın `index`'teki şarj durağını alternatifle değiştirir ve planı yeniden ister.
    func replace(stopAt index: Int, with alternative: StopAlternative) {
        guard let stop = chargeStop(at: index), let original = stop.station else { return }
        var updated = constraints
        updated.replace(original.id, with: alternative.station.id)
        edit(
            updated, preferences: nil,
            kind: .replaced(
                from: original, to: alternative.station, arrivalBefore: stop.arrivalBatteryPercent,
                quotedDelta: alternative.tripDeltaMinutes))
    }

    /// Seçili planın `index`'teki şarj durağının istasyonundan kaçınır ve planı yeniden ister. `permanently` ise
    /// istasyon tercihlerdeki kalıcı listeye de eklenir.
    func avoid(stopAt index: Int, permanently: Bool, preferences: RoutePreferencesModel) {
        guard let station = chargeStop(at: index)?.station else { return }
        var updated = constraints
        updated.avoid(station.id)
        edit(
            updated, preferences: permanently ? preferences : nil,
            kind: .avoided(station, permanently: permanently))
    }

    /// Şeritteki "Geri al": önceki kısıtlar ve bellekteki önceki plan geri gelir; "Her zaman" kaçınması
    /// tercihlerden de çıkar.
    func undo() {
        guard let snapshot = undoSnapshot else { return }
        revert(to: snapshot)
        dismissChange()
    }

    /// Şerit kapandı; değişiklik artık geri alınamaz.
    func dismissChange() {
        change = nil
        undoSnapshot = nil
    }

    private func chargeStop(at index: Int) -> RoutePlanStop? {
        guard let plan = selectedPlan, plan.stops.indices.contains(index), plan.stops[index].isCharge else {
            return nil
        }
        return plan.stops[index]
    }

    private func edit(_ updated: RoutePlanConstraints, preferences: RoutePreferencesModel?, kind: PendingEdit.Kind) {
        guard let requested, case .loaded(let plans) = state, let current = selectedPlan else { return }
        var permanentlyAvoided: Station.ID?
        if let preferences, case .avoided(let station, true) = kind {
            preferences.avoidStation(station)
            permanentlyAvoided = station.id
        }
        let snapshot = Snapshot(
            input: requested, constraints: constraints, plans: plans, selectedID: current.id, request: lastRequest,
            preferences: preferences, permanentlyAvoided: permanentlyAvoided)
        dismissChange()
        constraints = updated
        pendingEdit = PendingEdit(kind: kind, snapshot: snapshot, previousPlan: current)
        start(Input(draft: requested.draft, preferences: preferences?.preferences ?? requested.preferences))
    }

    private func finish(_ edit: PendingEdit) {
        guard let plan = selectedPlan else { return }
        switch edit.kind {
        case .replaced(let from, let to, let before, let quotedDelta):
            // Kullanıcının kartta gördüğü fark (sapma dahil, backend hesabı) şeritte de aynı kalır.
            let after = plan.stops.first { $0.station?.id == to.id }?.arrivalBatteryPercent
            change = PlanChange(
                kind: .replaced(from: from, to: to, arrivalBefore: before, arrivalAfter: after),
                deltaMinutes: quotedDelta)
        case .avoided(let station, _):
            change = PlanChange(
                kind: .avoided(station),
                deltaMinutes: plan.totalDurationMinutes - edit.previousPlan.totalDurationMinutes)
        }
        undoSnapshot = edit.snapshot
    }

    /// Önceki hali geri getirir: istek girdileri, kısıtlar, planlar ve seçim; kalıcı kaçınma tercihlerden çıkar.
    private func revert(to snapshot: Snapshot) {
        task?.cancel()
        pendingEdit = nil
        if let station = snapshot.permanentlyAvoided {
            snapshot.preferences?.removeAvoidedStation(station)
        }
        requested = snapshot.input
        constraints = snapshot.constraints
        lastRequest = snapshot.request
        state = .loaded(snapshot.plans)
        selectedID = snapshot.selectedID
    }
}

// MARK: - Uyarılar

extension PlanResultModel {
    /// Seçili planın uyarısı daha önce bildirilmediyse bildirir. Plan gelince ve seçim değişince çağrılır.
    func noticeWarning() {
        guard let plan = selectedPlan, !warnedPlans.contains(plan.id),
            let notice = PlanWarningNotice(plan.warnings)
        else { return }
        warnedPlans.insert(plan.id)
        warning = notice
    }

    /// Uyarı bildirimi kapandı.
    func dismissWarning() {
        warning = nil
    }
}

/// Plan sonucundaki bildirim şeridinin içeriği: son düzenlemenin özeti.
struct PlanChange: Equatable, Identifiable {
    enum Kind: Equatable {
        /// Durak değiştirildi; yüzdeler eski ve yeni istasyona varıştaki batarya.
        case replaced(from: Station, to: Station, arrivalBefore: Int?, arrivalAfter: Int?)
        /// İstasyondan kaçınıldı.
        case avoided(Station)
        /// Düzenlemeyle plan alınamadı; önceki plan kaldı. Geri alınacak bir şey yoktur.
        case failed
    }

    let id = UUID()
    let kind: Kind
    /// Yolculuğun süresindeki fark (dk): değiştirmede seçilen kartın farkı, kaçınmada iki planın farkı.
    let deltaMinutes: Int

    var canUndo: Bool { kind != .failed }
}

/// Süren bir düzenleme: ne yapıldığı, geri alınacak hal ve düzenlenen plan.
private struct PendingEdit {
    enum Kind {
        /// `quotedDelta`: seçilen alternatifin kartındaki süre farkı.
        case replaced(from: Station, to: Station, arrivalBefore: Int?, quotedDelta: Int)
        case avoided(Station, permanently: Bool)
    }

    let kind: Kind
    let snapshot: Snapshot
    let previousPlan: RoutePlan

    /// Yeni planlardan hangisi seçilecek: değiştirmede yeni istasyonu içeren ilk plan.
    func selects(_ plan: RoutePlan) -> Bool {
        guard case .replaced(_, let station, _, _) = kind else { return false }
        return plan.stops.contains { $0.station?.id == station.id }
    }
}

/// Düzenlemeden önceki hal.
@MainActor
private struct Snapshot {
    let input: PlanResultModel.Input
    let constraints: RoutePlanConstraints
    let plans: [RoutePlan]
    let selectedID: RoutePlan.ID?
    let request: RoutePlanRequest?
    /// Kalıcı kaçınmada tercihlerin modeli ve eklenen istasyon; geri alınınca çıkarılır.
    let preferences: RoutePreferencesModel?
    let permanentlyAvoided: Station.ID?
}
