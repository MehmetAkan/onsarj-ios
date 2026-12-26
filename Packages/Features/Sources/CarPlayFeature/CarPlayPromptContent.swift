import Foundation
import Localization
import OnsarjCore

/// Araçtaki uyarının içeriği: başlık ve alt başlık çeşitleri, düğmeler, süre ve kaçırılan uyarıyı yeniden açan
/// düğmenin adı. Debug'daki araç önizlemesi de aynı içeriği taklit eder.
///
/// Apple aracın ekranına sığan ilk çeşidi gösterir; çeşitler uzundan kısaya dizilir ve en kısası da tek başına
/// anlamlıdır ("Şarj durağına varıldı"). Durakta ve hedefte yönlendirme durmuştur, uyarı sürücü seçene kadar kalır;
/// yönlendirme sürerken (batarya sorusu, yeni plan) sıradaki dönüşü uzun süre örtmemek için süreyle kapanır.
/// Kaçırılan uyarı gezinme çubuğundaki düğmeyle yeniden açılır.
public struct CarPlayPromptContent: Equatable {
    public enum Action: Equatable {
        case startCharging
        case skipStop
        /// "Şarj bitti": batarya listesi açılır.
        case chooseChargedBattery
        /// Batarya sorusu: liste açılır.
        case chooseCheckedBattery
        case dismissBatteryCheck
        case applyProposal
        case dismissProposal
        case finishTrip
    }

    public struct Button: Equatable {
        public let title: String
        public let action: Action
    }

    /// Yönlendirme sürerken uyarının ekranda kaldığı süre (sn).
    public static let guidingDuration: TimeInterval = 20

    public let titles: [String]
    public let subtitles: [String]
    public let primary: Button
    public let secondary: Button?
    /// Kaçırılan uyarıyı yeniden açan gezinme çubuğu düğmesi.
    public let reopenTitle: String
    /// Uyarının ekranda kalma süresi; 0 ise sürücü seçene kadar.
    public let duration: TimeInterval

    public init(_ prompt: CarPlayStopPrompt, locale: Locale = .current) {
        self =
            switch prompt {
            case .arrivedAtCharger(_, let name, let minutes): Self.arrivedAtCharger(name, minutes, locale)
            case .charging(_, let name, _): Self.charging(name)
            case .batteryCheck(_, let departed, _): Self.batteryCheck(departed: departed)
            case .proposal(_, let arrival, let delta, let chargeStops):
                Self.proposal(arrival: arrival, delta: delta, chargeStops: chargeStops, locale: locale)
            case .arrivedAtDestination(let name): Self.arrivedAtDestination(name)
            }
    }

    private init(
        titles: [String],
        subtitles: [String],
        primary: Button,
        secondary: Button?,
        reopenTitle: String,
        duration: TimeInterval
    ) {
        self.titles = titles
        self.subtitles = subtitles
        self.primary = primary
        self.secondary = secondary
        self.reopenTitle = reopenTitle
        self.duration = duration
    }

    private static func arrivedAtCharger(_ name: String, _ minutes: Int?, _ locale: Locale) -> Self {
        Self(
            titles: [format("navigation.stop.arrived", name), text("carplay.stop.arrived.short")],
            subtitles: minutes.map {
                [format("navigation.stop.plannedCharge", TravelFormat.duration(minutes: $0, locale: locale))]
            } ?? [],
            primary: Button(title: text("navigation.stop.startCharging"), action: .startCharging),
            secondary: Button(title: text("navigation.stop.skip"), action: .skipStop),
            reopenTitle: text("carplay.prompt.stop"), duration: 0)
    }

    private static func charging(_ name: String) -> Self {
        Self(
            titles: [format("navigation.stop.charging", name), text("carplay.stop.charging.short")], subtitles: [],
            primary: Button(title: text("navigation.stop.finishCharging"), action: .chooseChargedBattery),
            secondary: nil, reopenTitle: text("carplay.prompt.charging"), duration: 0)
    }

    private static func batteryCheck(departed: Bool) -> Self {
        let title = departed ? "navigation.batteryCheck.departed.title" : "navigation.batteryCheck.estimate.title"
        return Self(
            titles: [text(title), text("carplay.battery.title")], subtitles: [text("carplay.battery.question")],
            primary: Button(title: text("carplay.battery.choose"), action: .chooseCheckedBattery),
            secondary: Button(
                title: text(departed ? "navigation.batteryCheck.skip" : "common.cancel"),
                action: .dismissBatteryCheck),
            reopenTitle: text("carplay.prompt.battery"), duration: guidingDuration)
    }

    private static func proposal(arrival: Date?, delta: Int?, chargeStops: Int, locale: Locale) -> Self {
        Self(
            titles: [text("navigation.replan.proposal.title")],
            subtitles: proposalDetails(arrival: arrival, delta: delta, chargeStops: chargeStops, locale: locale),
            primary: Button(title: text("navigation.replan.apply"), action: .applyProposal),
            secondary: Button(title: text("carplay.proposal.keep"), action: .dismissProposal),
            reopenTitle: text("carplay.prompt.plan"), duration: guidingDuration)
    }

    private static func arrivedAtDestination(_ name: String?) -> Self {
        let arrived = text("navigation.arrived")
        return Self(
            titles: name.map { [format("navigation.arrived.named", $0), arrived] } ?? [arrived], subtitles: [],
            primary: Button(title: text("navigation.finish"), action: .finishTrip), secondary: nil,
            reopenTitle: text("navigation.end.confirm"), duration: 0)
    }

    /// Önerinin alt başlığı: varış saati, farkı ve şarj durağı sayısı; kısa çeşidi yalnızca varış ve fark.
    private static func proposalDetails(arrival: Date?, delta: Int?, chargeStops: Int, locale: Locale) -> [String] {
        let stops = format("navigation.replan.proposal.stops", chargeStops)
        guard let arrival else { return [stops] }
        let clock = arrival.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
        let short = format("carplay.proposal.arrival", clock)
        guard let delta else { return [format("navigation.replan.proposal.arrival", clock, stops), short] }
        let magnitude = TravelFormat.duration(minutes: abs(delta), locale: locale)
        let signed = format(delta < 0 ? "navigation.replan.delta.earlier" : "navigation.replan.delta.later", magnitude)
        return [
            format("navigation.replan.proposal.arrivalDelta", clock, signed, stops),
            format("carplay.proposal.arrivalDelta", clock, signed), short,
        ]
    }

    /// Batarya listesinin satırı ("%80").
    public static func batteryLabel(_ percent: Int) -> String {
        format("navigation.stop.battery.value", percent)
    }

    static func text(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }
}

/// Araçta seçilen batarya: çubuk yerine kısa bir liste (sürücü yazmaz, kaydırmaz). İlk satır önerilen değerdir
/// (planlanan çıkış ya da tahmin); ardından sabit basamaklar artan sırayla, önerilenle aynı olan yazılmaz.
public enum CarPlayBatteryOptions {
    /// Şarjdan sonra: planlanan çıkış ve tipik bitiş seviyeleri.
    public static let chargedSteps = [70, 80, 90, 100]
    /// Batarya sorusunda: geniş aralık.
    public static let checkSteps = [20, 40, 60, 80, 100]

    public static func options(suggested: Int?, steps: [Int]) -> [Int] {
        guard let suggested else { return steps }
        let clamped = min(max(suggested, 0), 100)
        return [clamped] + steps.filter { $0 != clamped }
    }
}
