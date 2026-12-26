import Foundation
import Observation
import OnsarjDomain

/// Araçtan navigasyon başlatmanın akışı: açılış listesi → (gerekirse batarya) → plan → özet ve "Başlat".
///
/// Şablonlardan bağımsızdır: araçta Apple'ın şablonları (`CarPlayLauncher`), Debug'daki araç önizlemesinde taklit
/// görünüm aynı modeli çizer. Plan telefondaki Son ve Kayıtlı planlarda olduğu gibi güncel verilerle yeniden
/// hesaplanır; listedeki eski özet kullanılmaz.
@MainActor
@Observable
public final class CarPlayLaunchModel {
    /// Akışın adımı.
    public enum Phase: Equatable {
        /// Liste kapalı; araçta harita görünür.
        case closed
        /// Liste yükleniyor.
        case loading
        /// Plan başlatılamıyor (misafir, konum izni yok).
        case blocked(CarPlayLaunchBlocker)
        case list(CarPlayLaunchEntries)
        /// Ev ve İş dışındaki kayıtlı yerlerin listesi.
        case places([CarPlayPlanEntry])
        /// Batarya değeri yok ya da eski; sürücü seçer. `suggested` son bilinen değerdir.
        case battery(CarPlayPlanEntry, suggested: Int?)
        case planning(CarPlayPlanEntry)
        /// Planlar hesaplandı; özet ve "Başlat" (ilki önerilen).
        case preview(CarPlayPlanEntry, [RoutePlan])
        /// "Başlat"a basıldı; yolculuk oluşturuluyor.
        case starting(CarPlayPlanEntry)
        case failed(CarPlayPlanEntry, CarPlayLaunchFailure)
    }

    public private(set) var phase = Phase.closed
    @ObservationIgnored private let sources: CarPlayLaunchSources
    /// Son yüklenen liste; batarya ya da özetten geri dönülünce yeniden gösterilir.
    @ObservationIgnored private var entries: CarPlayLaunchEntries?

    public init(sources: CarPlayLaunchSources) {
        self.sources = sources
    }

    /// Liste açılır; plan başlatılamıyorsa nedeni gösterilir.
    public func open() async {
        phase = .loading
        if let blocker = await sources.blocker() {
            guard phase == .loading else { return }
            phase = .blocked(blocker)
            return
        }
        let entries = await sources.entries()
        guard phase == .loading else { return }
        self.entries = entries
        phase = .list(entries)
    }

    /// Açılış listesindeki "Kayıtlı yerler": diğer yerlerin listesi açılır.
    public func showPlaces() {
        guard let places = entries?.places, !places.isEmpty else { return }
        phase = .places(places)
    }

    /// Batarya listesinden, yer listesinden ya da özetten geri: açılış listesine dönülür (liste yeniden yüklenmez).
    public func showList() {
        guard let entries else {
            phase = .closed
            return
        }
        phase = .list(entries)
    }

    /// Bağlantı geldi: bağlantı yokken eksik yüklenen açılış listesi kendiliğinden yenilenir (CLAUDE.md 5.5). Sürücü
    /// başka bir adımdaysa ya da liste tamsa dokunulmaz.
    public func connectionRestored() async {
        guard case .list(let current) = phase, current.isIncomplete else { return }
        let entries = await sources.entries()
        guard phase == .list(current) else { return }
        self.entries = entries
        phase = .list(entries)
    }

    /// Akış kapanır; süren istek sonuçlanınca yok sayılır.
    public func close() {
        phase = .closed
    }

    /// Yarım kalan yolculuğa devam: navigasyon sıradaki duraktan sürer.
    public func resume() async {
        if let blocker = await sources.blocker() {
            phase = .blocked(blocker)
            return
        }
        phase = .closed
        sources.resume()
    }

    /// Bir plan seçildi: batarya hazırsa plan hemen istenir, değilse sorulur.
    public func select(_ entry: CarPlayPlanEntry) async {
        phase = .planning(entry)
        switch await sources.planner.battery() {
        case .ready(let level):
            await plan(entry, battery: level)
        case .ask(let suggested):
            guard phase == .planning(entry) else { return }
            phase = .battery(entry, suggested: suggested)
        case .noVehicle:
            guard phase == .planning(entry) else { return }
            phase = .failed(entry, .plan(.noVehicle))
        }
    }

    /// Batarya seçildi: değer saklanır ve plan istenir.
    public func chooseBattery(_ percent: Int) async {
        guard case .battery(let entry, _) = phase else { return }
        let level = BatteryLevel(percent: percent)
        phase = .planning(entry)
        await sources.planner.remember(level)
        await plan(entry, battery: level)
    }

    /// Hata sonrası "Tekrar dene": seçim baştan yapılır.
    public func retry() async {
        guard case .failed(let entry, _) = phase else { return }
        await select(entry)
    }

    /// "Başlat": seçilen planla yolculuk oluşturulur ve navigasyon açılır (telefonda da).
    public func start(_ planID: RoutePlan.ID) async {
        guard case .preview(let entry, let plans) = phase, let plan = plans.first(where: { $0.id == planID }) else {
            return
        }
        phase = .starting(entry)
        let started = await sources.start(plan)
        guard phase == .starting(entry) else { return }
        phase = started ? .closed : .failed(entry, .startFailed)
    }

    private func plan(_ entry: CarPlayPlanEntry, battery: BatteryLevel) async {
        let result = await sources.planner.plan(entry.draft, savedPlanID: entry.savedPlanID, battery: battery)
        guard phase == .planning(entry) else { return }
        switch result {
        case .success(let plans): phase = .preview(entry, Array(plans.prefix(Self.maximumPlans)))
        case .failure(let failure): phase = .failed(entry, .plan(failure))
        }
    }

    /// Önizlemede gösterilen en çok plan sayısı (Apple'ın rota seçenekleri).
    static let maximumPlans = 3
}

/// Araçtan başlatmanın hatası.
public enum CarPlayLaunchFailure: Equatable, Sendable {
    case plan(CarPlayPlanFailure)
    /// Plandan yolculuk oluşturulamadı (bağlantı yok, plan süresi dolmuş).
    case startFailed

    public var isRetryable: Bool {
        switch self {
        case .plan(let failure): failure.isRetryable
        case .startFailed: true
        }
    }
}

/// Akışın uygulama katmanından aldıkları.
public struct CarPlayLaunchSources {
    let blocker: @MainActor () async -> CarPlayLaunchBlocker?
    let entries: @MainActor () async -> CarPlayLaunchEntries
    let resume: @MainActor () -> Void
    let planner: CarPlayRoutePlanner
    let start: @MainActor (RoutePlan) async -> Bool

    /// - Parameters:
    ///   - blocker: Plan başlatılamıyorsa nedeni; liste açılırken ve devam edilirken sorulur.
    ///   - entries: Açılış listesi.
    ///   - resume: Yarım kalan yolculuğa devam.
    ///   - planner: Plan isteği.
    ///   - start: Plandan yolculuk oluşturup navigasyonu açar; başarısızsa `false`.
    public init(
        blocker: @escaping @MainActor () async -> CarPlayLaunchBlocker?,
        entries: @escaping @MainActor () async -> CarPlayLaunchEntries,
        resume: @escaping @MainActor () -> Void,
        planner: CarPlayRoutePlanner,
        start: @escaping @MainActor (RoutePlan) async -> Bool
    ) {
        self.blocker = blocker
        self.entries = entries
        self.resume = resume
        self.planner = planner
        self.start = start
    }
}
