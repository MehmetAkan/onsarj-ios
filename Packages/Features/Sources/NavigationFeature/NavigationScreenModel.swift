import DesignSystem
import Foundation
import NavigationEngine
import Observation
import OnsarjCore
import OnsarjDomain

/// Navigasyon ekranının durumu: oturumu (`NavigationSession`) başlatır, olaylarını dinler ve yolculuk kaydını
/// (`JourneyRepository`) durak akışıyla ilerletir.
///
/// **Durak akışı** (sözleşmedeki geçişler): şarj durağına varınca `arriveAtCharger`; "Şarja başla" `startCharging`,
/// "Şarj bitti" `finishCharging` (istasyonla), "Durağı atla" `skipCharger`. Kullanıcı durağına varış yolculuğu
/// değiştirmez. Hedefe varınca `complete`, hedeften önce bitirmek `cancel`.
///
/// **Yeniden plan** (`PlanUpdater`): "Durağı atla", "Şarj bitti" ve kalan yolu `detourThresholdMeters` kadar uzatan
/// sapmadan sonra yeni plan hesaplanır ve **her zaman** öneri olarak sunulur: sürücü onaylamadan plan değişmez.
/// "Uygula" ile navigasyon yeni planla sürer ve "Plan güncellendi" bildirimi çıkar; "Şimdiki planla devam" ile öneri
/// kapanır. Hesap alınamazsa sessizce mevcut planla devam edilir.
///
/// **Bağlantı:** Eylemler sıraya alınır ve sırayla gönderilir (`JourneySync`); bağlantı yoksa navigasyon sürer.
/// Navigasyon boyunca konum ~12 sn'de bir bildirilir ve bekleyen eylemler yeniden denenir (`PositionReporter`).
@MainActor
@Observable
public final class NavigationScreenModel {
    /// Durakta kullanıcının yaptığı; SDK bir sonraki bacağa geçse de kart bu duruma göre kalır.
    enum StopState: Equatable {
        case none
        case arrivedAtCharger(stopIndex: Int)
        case charging(stopIndex: Int)
    }

    /// Sapma bu kadar yol eklerse yeni plan önerilir.
    static let detourThresholdMeters = 5_000.0
    /// Şarj durağında bataryanın bir dokunuşta değiştiği yüzde.
    static let batteryStep = 5

    private(set) var plan: RoutePlan
    let session: NavigationSession
    /// Navigasyon haritasının kamerası: takip, seçilen yakınlık, konuma dönüş.
    let camera = NavigationCameraControl()
    /// Harita düğmelerinin dokununca görünüp kaybolması.
    let mapControls = MapControlsVisibility()
    private(set) var stopState: StopState = .none
    private(set) var failure: NavigationFailure?
    /// Önerilen yeni plan; sürücü uygulayana ya da reddedene kadar durur.
    private(set) var proposal: RoutePlan?
    /// Önerilen plan uygulandı bildirimi ("Plan güncellendi"); süresi dolunca `dismissToast`.
    private(set) var toast: StatusToast?
    /// Sürücünün şarj durağında düzelttiği batarya; `nil` ise planın çıkış bataryası.
    private(set) var batteryOverride: Int?
    /// Navigasyonu bitirme onayı açık mı.
    var confirmingEnd = false

    @ObservationIgnored private var request: NavigationRequest?
    @ObservationIgnored private let sync: JourneySync
    @ObservationIgnored private let reporter: PositionReporter
    @ObservationIgnored private let updater: PlanUpdater
    @ObservationIgnored private let onPlanApplied: (RoutePlan) -> Void
    @ObservationIgnored private let onClose: () -> Void
    @ObservationIgnored private var listening: Task<Void, Never>?

    /// - Parameters:
    ///   - session: Uygulamanın tek navigasyon oturumu.
    ///   - plan: Yolculuğun etkin planı.
    ///   - journey: Plandan oluşturulmuş (ya da yarıda kalmış) yolculuk.
    ///   - journeys: Yolculuk kaydı.
    ///   - replanner: Yolda yeniden plan.
    ///   - onPlanApplied: Yolculuğun etkin planı değişti (cihazdaki kopya yenilenmeli).
    ///   - onClose: Ekran kapanmalı (navigasyon bitti ya da başlatılamadı).
    public init(
        session: NavigationSession,
        plan: RoutePlan,
        journey: Journey,
        journeys: any JourneyRepository,
        replanner: any JourneyReplanning,
        onPlanApplied: @escaping (RoutePlan) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.session = session
        self.plan = plan
        request = NavigationRequest(plan: plan)
        let sync = JourneySync(journey: journey, repository: journeys)
        self.sync = sync
        reporter = PositionReporter(journeyID: journey.id, repository: journeys, sync: sync)
        updater = PlanUpdater(replanner: replanner, journeys: journeys, sync: sync)
        self.onPlanApplied = onPlanApplied
        self.onClose = onClose
        stopState = Self.initialStopState(journey: journey, plan: plan, location: journey.lastCheckpoint)
    }

    /// Planın başlangıç dışındaki durakları; `NavigationRequest.stops` ile aynı sıra.
    var stops: [RoutePlanStop] {
        plan.stops.filter { $0.kind != .origin }
    }

    /// Alt şeritteki eylem kartı; durakta ya da hedefte değilken `nil`.
    var stopCard: StopActionCard.Content? {
        if session.status.phase == .arrived {
            return .arrivedAtDestination(name: stops.last.flatMap(NavigationSummary.name(of:)))
        }
        switch stopState {
        case .none:
            return nil
        case .arrivedAtCharger(let index):
            let stop = stops[safe: index]
            return .arrivedAtCharger(
                name: stop.flatMap(NavigationSummary.name(of:)) ?? "", chargeMinutes: stop?.charging?.chargeMinutes)
        case .charging(let index):
            return .charging(
                name: stops[safe: index].flatMap(NavigationSummary.name(of:)) ?? "", batteryPercent: chargedBattery)
        }
    }

    /// Şarj durağında onaylanacak batarya: sürücünün düzelttiği ya da planın çıkış bataryası.
    var chargedBattery: Int? {
        guard case .charging(let index) = stopState, let stop = stops[safe: index] else { return nil }
        return batteryOverride ?? stop.departureBatteryPercent ?? stop.arrivalBatteryPercent
    }

    // MARK: - Yaşam döngüsü

    /// Ekran açılınca: yolculuğu başlatır ve rotayı hesaplatır. Yarıda kalan yolculukta sıradaki duraktan sürer.
    func start() async {
        guard let request else {
            failure = .noRoute
            return
        }
        listen()
        await sync.send(.start, when: { $0 == .created })
        failure = await session.start(request, fromStop: resumeStopIndex)
        startReporting()
    }

    func retry() async {
        failure = nil
        guard let request else { return }
        failure = await session.start(request, fromStop: session.status.nextStopIndex)
        startReporting()
    }

    /// "Bitir" onaylandı: hedefe varıldıysa tamamlar, değilse iptal eder.
    func end() async {
        confirmingEnd = false
        let arrived = session.status.phase == .arrived
        stopListening()
        await sync.send(arrived ? .complete : .cancel, when: { !$0.isFinished })
        onClose()
    }

    /// Navigasyon başlatılamadı, kullanıcı kapattı: yolculuk sunucuda yarıda kalır, sonra sürdürülebilir.
    func close() {
        stopListening()
        onClose()
    }

    // MARK: - Durak akışı

    func startCharging() async {
        guard case .arrivedAtCharger(let index) = stopState else { return }
        stopState = .charging(stopIndex: index)
        await sync.send(.startCharging, when: { $0 == .atCharger })
    }

    /// Şarj durağında bataryayı `batteryStep` kadar değiştirir (`direction`: +1 ya da -1).
    func adjustBattery(_ direction: Int) {
        guard let current = chargedBattery else { return }
        batteryOverride = BatteryLevel(percent: current + direction * Self.batteryStep).percent
    }

    func finishCharging() async {
        guard case .charging(let index) = stopState else { return }
        let battery = chargedBattery.map { BatteryLevel(percent: $0) }
        stopState = .none
        batteryOverride = nil
        await sync.send(.finishCharging(stationID: stops[safe: index]?.station?.id), when: { $0 == .charging })
        await replan(at: index, battery: battery)
    }

    func skipStop() async {
        guard case .arrivedAtCharger(let index) = stopState else { return }
        stopState = .none
        await sync.send(.skipCharger, when: { $0 == .atCharger })
        await replan(at: index, battery: stops[safe: index]?.arrivalBatteryPercent.map { BatteryLevel(percent: $0) })
    }

    // MARK: - Olaylar

    private func listen() {
        listening?.cancel()
        let events = session.events
        listening = Task { [weak self] in
            for await event in events {
                await self?.handle(event)
            }
        }
    }

    private func startReporting() {
        guard failure == nil else { return }
        let session = session
        reporter.start { session.status.location }
    }

    private func stopListening() {
        session.stop()
        listening?.cancel()
        reporter.stop()
        updater.cancel()
    }

    private func handle(_ event: NavigationEvent) async {
        switch event {
        case .arrivedAtStop(let index):
            guard stops[safe: index]?.isCharge == true else { return }
            stopState = .arrivedAtCharger(stopIndex: index)
            await sync.send(.arriveAtCharger, when: { $0 == .navigating })
        case .arrivedAtDestination:
            stopState = .none
            reporter.stop()
            await sync.send(.complete, when: { !$0.isFinished && $0 != .created })
        case .rerouted(let addedMeters):
            guard addedMeters >= Self.detourThresholdMeters, stopState == .none else { return }
            await replanAfterDetour()
        }
    }

    // MARK: - Sürdürme

    private var resumeStopIndex: Int {
        guard let location = sync.journey.lastCheckpoint?.position.coordinate else { return 0 }
        return ResumePoint.nextStopIndex(points: plan.stops.map(\.coordinate), location: location)
    }

    private static func initialStopState(
        journey: Journey, plan: RoutePlan, location: JourneyCheckpoint?
    ) -> StopState {
        guard journey.state == .atCharger || journey.state == .charging,
            let coordinate = location?.position.coordinate
        else { return .none }
        let index = ResumePoint.nextStopIndex(points: plan.stops.map(\.coordinate), location: coordinate)
        return journey.state == .charging ? .charging(stopIndex: index) : .arrivedAtCharger(stopIndex: index)
    }
}

// MARK: - Yeniden plan

extension NavigationScreenModel {
    /// Önerilen plan uygulanır; navigasyon yeni planla yeniden başlar.
    func applyProposal() async {
        guard let proposal else { return }
        self.proposal = nil
        await adopt(proposal)
    }

    /// Öneri reddedildi; navigasyon mevcut planla sürer.
    func dismissProposal() {
        proposal = nil
    }

    /// Durakta ("Durağı atla", "Şarj bitti") yeni plan önerisi: sürücü o duraktadır, geçilmemiş duraklar sonrakilerdir.
    private func replan(at stopIndex: Int, battery: BatteryLevel?) async {
        guard let battery, let position = currentPosition else { return }
        let via = ReplanInput.remainingWaypoints(stops: plan.stops, fromStop: stopIndex + 1)
        let request = JourneyReplanRequest(journeyID: sync.journey.id, position: position, battery: battery, via: via)
        guard let newPlan = await updater.replan(request), stopState == .none else { return }
        proposal = newPlan
    }

    /// Sapma sonrası yeni plan önerisi: batarya bulunulan bacaktaki tahmindir.
    private func replanAfterDetour() async {
        let status = session.status
        guard let position = currentPosition,
            let battery = ReplanInput.estimatedBattery(
                stops: plan.stops, nextStopIndex: status.nextStopIndex,
                distanceToNextStopMeters: status.distanceToNextStopMeters)
        else { return }
        let via = ReplanInput.remainingWaypoints(stops: plan.stops, fromStop: status.nextStopIndex)
        let request = JourneyReplanRequest(journeyID: sync.journey.id, position: position, battery: battery, via: via)
        guard let newPlan = await updater.replan(request), stopState == .none else { return }
        proposal = newPlan
    }

    private var currentPosition: GeoCoordinate? {
        session.status.location ?? sync.journey.lastCheckpoint?.position.coordinate
    }

    /// Plan yolculuğa uygulanırsa navigasyon yeni planın başından (güncel konumdan) yeniden başlar.
    private func adopt(_ newPlan: RoutePlan) async {
        guard let newRequest = NavigationRequest(plan: newPlan), await updater.apply(newPlan) else { return }
        plan = newPlan
        request = newRequest
        proposal = nil
        failure = await session.start(newRequest)
        onPlanApplied(newPlan)
        toast = .success(NavigationText.localized("navigation.replan.updated"))
    }

    func dismissToast() {
        toast = nil
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
