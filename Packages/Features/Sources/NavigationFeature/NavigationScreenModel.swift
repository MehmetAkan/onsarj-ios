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
/// kapanır. Hesap alınamazsa sessizce mevcut planla devam edilir. Sürücünün menüden seçtiği bir yere "Uğra" demesi
/// de aynı öneri kartına varır; orada hata sessiz değildir (`NavigationScreenModel+Place`).
///
/// **Bağlantı:** Eylemler sıraya alınır ve sırayla gönderilir (`JourneySync`); bağlantı yoksa navigasyon sürer.
/// Navigasyon boyunca konum ~12 sn'de bir bildirilir ve bekleyen eylemler yeniden denenir (`PositionReporter`).
/// Uygulama ön plandayken yolculuğun canlı hali dinlenir: sunucunun tahmini varış saatini ve sıradaki durağın
/// bataryasını günceller, sunucunun yazdığı bekleyen plan öneri olarak sunulur (`NavigationScreenModel+Live`).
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
    private(set) var plan: RoutePlan
    let session: NavigationSession
    /// Navigasyon haritasının kamerası: takip, seçilen yakınlık, konuma dönüş.
    let camera = NavigationCameraControl()
    /// Harita düğmelerinin dokununca görünüp kaybolması.
    let mapControls = MapControlsVisibility()
    /// "Şarj" şeridi; `NavigationScreenModel+Charging`.
    let chargeStops = ChargeStopsBrowser()
    private(set) var stopState: StopState = .none
    private(set) var failure: NavigationFailure?
    /// Önerilen yeni plan; sürücü uygulayana ya da reddedene kadar durur.
    var proposal: RoutePlan?
    /// Öneri yer kartından ("Uğra", "Buraya") geldi.
    var isPlaceProposal = false
    /// Yer kartından gelen öneri uygulandıkça artar; ekran yer aramasını (pinler ve etiket) bunu izleyerek kaldırır.
    var appliedPlacePlans = 0
    /// Önerilen plan uygulandı bildirimi ("Plan güncellendi") ya da "Uğra" hatası; süresi dolunca `dismissToast`.
    var toast: StatusToast?
    /// Sürücü düğmeye basmadan şarj durağından ayrıldı; bataryanın düzeltilmesi istenir (`+Departure`).
    var batteryCheck: BatteryCheck?
    /// Şarjdan sonra "Cihaz sorunsuz çalıştı mı?" (yalnızca telefonda).
    let chargeFeedback: ChargeFeedbackPrompt
    /// Menüden seçilen yerin kartı ("Uğra"); `NavigationScreenModel+Place`.
    var placePreview: PlacePreview?
    /// Haritada dokunulan ara durağın kartı ("Rotadan çıkar"); `NavigationScreenModel+Stops`.
    var selectedStop: RouteStopPreview?
    /// Sürücünün şarj durağında düzelttiği batarya; `nil` ise planın çıkış bataryası.
    private(set) var batteryOverride: Int?
    /// Navigasyonu bitirme onayı açık mı.
    var confirmingEnd = false
    /// Yolculuğun canlı hali: son tahmin ve sunulmuş planlar (`NavigationScreenModel+Live`).
    var live = LiveJourney()
    /// Cihazın bağlantısı yok; alt şeritteki tahminlerin güncel olmadığı gösterilir (`NavigationScreenModel+Live`).
    var isOffline = false

    @ObservationIgnored private var request: NavigationRequest?
    /// Yolculuğun eylem sırası, konum bildirimi ve yeniden planı. Hedef değişse de ("Buraya") yolculuk aynı kalır.
    @ObservationIgnored let sync: JourneySync
    @ObservationIgnored private let reporter: PositionReporter
    @ObservationIgnored let updater: PlanUpdater
    @ObservationIgnored private let onPlanApplied: (RoutePlan) -> Void
    @ObservationIgnored private let onClose: () -> Void
    @ObservationIgnored private let onEnded: () -> Void
    @ObservationIgnored private var listening: Task<Void, Never>?
    /// `start()` bir kez çalışır: uygulama katmanı modeli kurunca başlatır, ekran sonradan açılsa da yeniden başlamaz.
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored let liveUpdates: any JourneyLiveUpdating
    /// Canlı akışı tüketen görev; uygulama arka plandayken ve navigasyon bitince `nil`.
    @ObservationIgnored var liveTask: Task<Void, Never>?
    /// Bağlantı durumunun kaynağı; testler kendi akışını verir.
    @ObservationIgnored let connectivity: @Sendable () -> AsyncStream<Bool>
    /// Bağlantı durumunu izleyen görev; canlı akışla birlikte açılıp kapanır.
    @ObservationIgnored var connectivityTask: Task<Void, Never>?
    /// Navigasyon bitti ya da ekran kapandı; canlı akış yeniden açılmaz.
    @ObservationIgnored private(set) var isClosed = false

    /// - Parameters:
    ///   - session: Uygulamanın tek navigasyon oturumu.
    ///   - plan: Yolculuğun etkin planı.
    ///   - journey: Plandan oluşturulmuş (ya da yarıda kalmış) yolculuk.
    ///   - journeys: Yolculuk kaydı.
    ///   - replanner: Yolda yeniden plan (hedef değiştirme, "Buraya", dahil).
    ///   - liveUpdates: Yolculuğun canlı hali (tahmin, sunucunun bekleyen planı).
    ///   - connectivity: Cihazın bağlantı durumu; varsayılanı `NetworkReachability`.
    ///   - chargeFeedback: Şarj sonucunun gönderileceği yer; `nil` ise soru sorulmaz.
    ///   - isChargeFeedbackEnabled: `features.charge_feedback` açık mı.
    ///   - onPlanApplied: Yolculuğun etkin planı değişti (cihazdaki kopya yenilenmeli).
    ///   - onClose: Ekran kapanmalı (navigasyon bitti ya da başlatılamadı).
    ///   - onEnded: Sürücü "Bitir"i onayladı (telefonda ya da araçta) ya da hedefe varılıp yolculuk tamamlandı;
    ///     başlatılamayan ya da kapatılan navigasyonda çağrılmaz. Navigasyon durmadan önce çağrılır.
    public init(
        session: NavigationSession,
        plan: RoutePlan,
        journey: Journey,
        journeys: any JourneyRepository,
        replanner: any JourneyReplanning,
        liveUpdates: any JourneyLiveUpdating,
        connectivity: @escaping @Sendable () -> AsyncStream<Bool> = NetworkReachability.updates,
        chargeFeedback: (any ChargeFeedbackSending)? = nil,
        isChargeFeedbackEnabled: @escaping @Sendable () async -> Bool = { false },
        onPlanApplied: @escaping (RoutePlan) -> Void,
        onClose: @escaping () -> Void,
        onEnded: @escaping () -> Void = {}
    ) {
        self.session = session
        self.plan = plan
        request = NavigationRequest(plan: plan)
        let sync = JourneySync(journey: journey, repository: journeys)
        self.sync = sync
        reporter = PositionReporter(journeyID: journey.id, repository: journeys, sync: sync)
        updater = PlanUpdater(replanner: replanner, journeys: journeys, sync: sync)
        self.liveUpdates = liveUpdates
        self.connectivity = connectivity
        self.chargeFeedback = ChargeFeedbackPrompt(
            sender: chargeFeedback, isEnabled: isChargeFeedbackEnabled, journey: journey.id)
        self.onPlanApplied = onPlanApplied
        self.onClose = onClose
        self.onEnded = onEnded
        stopState = Self.initialStopState(state: journey.state, plan: plan, location: journey.lastCheckpoint)
    }

    /// Hedefe kalan süre: sürüş ve kalan şarj süreleri (telefondaki alt şeritle aynı hesap, `NavigationSummary`).
    /// Araç ekranının tahmini de bunu gösterir; iki ekran aynı süreyi söyler.
    public var remainingTime: TimeInterval? {
        NavigationSummary(status: session.status, stops: stops, forecast: liveForecast, now: .now).remainingTime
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

    /// Alt şeritte bir kart (durak, öneri, hata) sürücünün kararını bekliyor; menü gizlenir, açık menü sayfası kapanır.
    var awaitsDecision: Bool {
        failure != nil || stopCard != nil || batteryCheck != nil || proposal != nil || placePreview != nil
            || selectedStop != nil || chargeFeedback.question != nil
    }

    /// Alt menü gösterilebilir mi: yönlendirme sürerken, bir kart karar beklemiyorken ve "Şarj" şeridi kapalıyken.
    var allowsMenu: Bool {
        !awaitsDecision && !chargeStops.isOpen && session.status.phase == .guiding
    }

    /// Şarj durağında onaylanacak batarya: sürücünün düzelttiği ya da planın çıkış bataryası.
    var chargedBattery: Int? {
        guard case .charging(let index) = stopState, let stop = stops[safe: index] else { return nil }
        return batteryOverride ?? stop.departureBatteryPercent ?? stop.arrivalBatteryPercent
    }

    // MARK: - Yaşam döngüsü

    /// Yolculuğu başlatır ve rotayı hesaplatır; yarıda kalan yolculukta sıradaki duraktan sürer. Uygulama katmanı
    /// modeli kurunca çağırır: telefon ekranı açılmadan da (araçtan başlatma, kilitli telefon) navigasyon başlar.
    /// Yalnızca ilk çağrı çalışır; ekranın açılışta yaptığı çağrı bir şey yapmaz.
    public func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        guard let request else {
            failure = .noRoute
            return
        }
        listen()
        await sync.restore()
        if sync.localState != sync.journey.state {
            stopState = Self.initialStopState(state: sync.localState, plan: plan, location: sync.journey.lastCheckpoint)
        }
        await sync.send(.start, when: { $0 == .created })
        failure = await session.start(request, fromStop: resumeStopIndex)
        startReporting()
        startLive()
    }

    func retry() async {
        failure = nil
        guard let request else { return }
        failure = await session.start(request, fromStop: session.status.nextStopIndex)
        startReporting()
    }

    /// "Bitir" onaylandı: hedefe varıldıysa tamamlar, değilse iptal eder.
    public func end() async {
        onEnded()
        confirmingEnd = false
        let arrived = session.status.phase == .arrived
        stopListening()
        await sync.send(arrived ? .complete : .cancel, when: { !$0.isFinished })
        onClose()
    }

    /// Navigasyon başlatılamadı, kullanıcı kapattı: yolculuk sunucuda yarıda kalır, sonra sürdürülebilir.
    public func close() {
        stopListening()
        onClose()
    }

    // MARK: - Durak akışı

    func startCharging() async {
        guard case .arrivedAtCharger(let index) = stopState else { return }
        stopState = .charging(stopIndex: index)
        await sync.send(.startCharging, when: { $0 == .atCharger })
    }

    /// Şarj durağında bataryayı çubuktan ayarlar; 0…100 dışı değer sınıra çekilir.
    func setBattery(_ percent: Int) {
        guard chargedBattery != nil else { return }
        batteryOverride = BatteryLevel(percent: percent).percent
    }

    func finishCharging() async {
        guard case .charging(let index) = stopState else { return }
        let battery = chargedBattery.map { BatteryLevel(percent: $0) }
        stopState = .none
        batteryOverride = nil
        let station = stops[safe: index]?.station
        await sync.send(.finishCharging(stationID: station?.id), when: { $0 == .charging })
        await chargeFeedback.ask(about: station)
        await replan(at: index, battery: battery)
    }

    func skipStop() async {
        guard case .arrivedAtCharger(let index) = stopState else { return }
        stopState = .none
        await sync.send(.skipCharger, when: { $0 == .atCharger })
        await replan(at: index, battery: nil)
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
        reporter.start(
            location: { session.status.location },
            onLocation: { [weak self] location in await self?.checkDeparture(at: location) })
    }

    /// Durak kartı kapanır (sürücü duraktan ayrıldı); düzeltilen batarya bırakılır.
    func leaveStop() {
        stopState = .none
        batteryOverride = nil
    }

    /// Sürücünün girdiği bataryayı güncel konumla bildirir.
    func reportBattery(_ battery: BatteryLevel) async {
        guard let position = currentPosition else { return }
        await reporter.reportBattery(battery, at: position)
    }

    private func stopListening() {
        isClosed = true
        stopLive()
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
            await replanOnRoute(fallbackBattery: nil)
        }
    }

    // MARK: - Sürdürme

    private var resumeStopIndex: Int {
        guard let location = sync.journey.lastCheckpoint?.position.coordinate else { return 0 }
        return ResumePoint.nextStopIndex(points: plan.stops.map(\.coordinate), location: location)
    }

    private static func initialStopState(
        state: JourneyState, plan: RoutePlan, location: JourneyCheckpoint?
    ) -> StopState {
        guard state == .atCharger || state == .charging,
            let coordinate = location?.position.coordinate
        else { return .none }
        let index = ResumePoint.nextStopIndex(points: plan.stops.map(\.coordinate), location: coordinate)
        return state == .charging ? .charging(stopIndex: index) : .arrivedAtCharger(stopIndex: index)
    }
}

// MARK: - Yeniden plan

extension NavigationScreenModel {
    /// Önerilen plan uygulanır; navigasyon yeni planla yeniden başlar. Yeni hedefe giden plan ("Buraya")
    /// uygulanamazsa sürücüye bildirilir; diğerlerinde hata sessizdir.
    func applyProposal() async {
        guard let proposal else { return }
        let fromPlace = isPlaceProposal
        dismissProposal()
        let newDestination = changesDestination(proposal)
        let applied = await adopt(
            proposal, announcing: newDestination ? "navigation.destination.updated" : "navigation.replan.updated")
        if applied, fromPlace { appliedPlacePlans += 1 }
        if !applied, newDestination {
            toast = .error(NavigationText.localized("navigation.destination.failed"))
        }
    }

    /// Öneri reddedildi; navigasyon mevcut planla sürer.
    func dismissProposal() {
        proposal = nil
        isPlaceProposal = false
    }

    /// Plan yolculuğa uygulanırsa navigasyon yeni planın başından (güncel konumdan) yeniden başlar.
    /// - Returns: Uygulandı mı; uygulanamadıysa mevcut plan sürer.
    private func adopt(_ newPlan: RoutePlan, announcing message: String) async -> Bool {
        guard let newRequest = NavigationRequest(plan: newPlan), await updater.apply(newPlan) else { return false }
        plan = newPlan
        request = newRequest
        proposal = nil
        failure = await session.start(newRequest)
        onPlanApplied(newPlan)
        toast = .success(NavigationText.localized(message))
        return true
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
