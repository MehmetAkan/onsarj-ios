import Foundation
import OnsarjCore
import OnsarjDomain

/// Araçtan başlatma akışının metinleri; araçtaki şablonlar ve Debug'daki taklit aynı metinleri kullanır.
public enum CarPlayLaunchText {
    /// Listenin ve gezinme çubuğundaki düğmenin başlığı.
    public static var title: String { text("carplay.launch.title") }
    public static var resumeSection: String { text("navigation.resume.title") }
    public static var recentSection: String { text("saved.recent.title") }
    public static var savedSection: String { text("saved.plans.title") }
    /// Diğer kayıtlı yerleri açan satır ve o listenin başlığı.
    public static var placesTitle: String { text("saved.places.title") }
    public static var start: String { text("carplay.launch.start") }
    public static var cancel: String { text("common.cancel") }
    public static var retry: String { text("common.retry") }
    public static var close: String { text("common.close") }
    public static var loading: String { text("carplay.launch.loading") }
    public static var batteryTitle: String { text("carplay.battery.title") }

    /// Batarya listesinin satırları: son bilinen değer (varsa) önce, ardından durak sonrası sorudaki basamaklar.
    public static func batteryOptions(suggested: Int?) -> [Int] {
        CarPlayBatteryOptions.options(suggested: suggested, steps: CarPlayBatteryOptions.checkSteps)
    }

    /// Batarya listesinin ilk satırının notu ("Son değer"); son bilinen değer yoksa `nil`.
    public static func batteryNote(suggested: Int?) -> String? {
        suggested.map { _ in text("carplay.battery.last") }
    }

    /// Yarım kalan yolculuğun satırı: başlık hedef, alt metin "Devam et".
    public static func resumeTitle(_ entry: CarPlayResumeEntry) -> String {
        entry.destinationName ?? text("carplay.launch.resumeUnnamed")
    }

    public static var resumeDetail: String { text("navigation.resume.continue") }

    /// Liste boşken: başlık ve açıklama. Listelerden biri alınamadıysa "alınamadı" denir.
    public static func empty(_ entries: CarPlayLaunchEntries) -> (title: String, message: String) {
        entries.isIncomplete
            ? (text("carplay.launch.failedTitle"), text("carplay.launch.failedMessage"))
            : (text("carplay.launch.emptyTitle"), text("carplay.launch.emptyMessage"))
    }

    /// Plan başlatılamayan durumun başlığı ve açıklaması; sürücüyü telefona yönlendirmez.
    public static func blocked(_ blocker: CarPlayLaunchBlocker) -> (title: String, message: String) {
        switch blocker {
        case .signInRequired: (text("carplay.launch.signInTitle"), text("carplay.launch.signInMessage"))
        case .locationRequired: (text("carplay.launch.locationTitle"), text("carplay.launch.locationMessage"))
        }
    }

    /// Hatanın metni; plan hataları telefondaki plan sonucuyla aynı.
    public static func failure(_ failure: CarPlayLaunchFailure) -> String {
        switch failure {
        case .startFailed: text("carplay.launch.startFailed")
        case .plan(.noVehicle): text("routePlanning.error.noVehicle")
        case .plan(.unreachable): text("routePlanning.error.unreachable")
        case .plan(.noRoute): text("routePlanning.error.noRoute")
        case .plan(.offline): text("routePlanning.error.offline")
        case .plan(.rateLimited): text("routePlanning.error.rateLimited")
        case .plan(.failed): text("routePlanning.error.failed")
        }
    }

    /// Planın özeti, uzundan kısaya: "Varış 14:20 · 2 şarj durağı", "Varış 14:20". Varış bilinmiyorsa durak sayısı.
    public static func summary(_ plan: RoutePlan, locale: Locale = .current) -> [String] {
        let stops = format("navigation.replan.proposal.stops", plan.chargeStopCount)
        guard let arrival = plan.destination?.arrivalTime else { return [stops] }
        let clock = arrival.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
        let short = format("carplay.proposal.arrival", clock)
        return [format("carplay.launch.summary", short, stops), short]
    }

    /// Planın süre ve mesafesi, biliniyorsa hedefteki batarya: "7 sa 31 dk · 774 km · Varışta %23". Durak sayısı
    /// özettedir (`summary`).
    public static func details(_ plan: RoutePlan, locale: Locale = .current) -> String {
        let duration = TravelFormat.duration(minutes: plan.totalDurationMinutes, locale: locale)
        let distance = TravelFormat.distance(km: plan.distanceKm, locale: locale)
        let travel = format("carplay.launch.summary", duration, distance)
        guard let percent = plan.destination?.arrivalBatteryPercent else { return travel }
        return format("carplay.launch.summary", travel, format("navigation.nextStop.battery", percent))
    }

    /// Başlangıcın adı (önizleme kartı): taslağın ilk noktası; kullanıcının konumuysa "Benim konumum". Ad verilmezse
    /// CarPlay hedefin adını iki kez yazıyordu ("Ev / Ev").
    public static func originName(_ entry: CarPlayPlanEntry) -> String {
        guard let name = entry.draft.origin.displayName, !name.isEmpty else {
            return text("routePlanning.currentLocation")
        }
        return name
    }

    /// Hedefin adı: planın son durağı, yoksa seçilen satırın başlığı.
    public static func destinationName(_ plan: RoutePlan, entry: CarPlayPlanEntry) -> String {
        guard case .destination(let point) = plan.destination?.kind, let name = point.displayName, !name.isEmpty
        else { return entry.title }
        return name
    }

    private static func text(_ key: String) -> String {
        CarPlayPromptContent.text(key)
    }

    private static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }
}
