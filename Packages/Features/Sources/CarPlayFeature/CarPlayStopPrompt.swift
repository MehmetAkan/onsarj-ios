import Foundation
import OnsarjDomain

/// Araç ekranında sürücünün kararını bekleyen durum; telefondaki navigasyonun kartlarının karşılığıdır. Uygulama
/// katmanı telefondaki durumu bu tipe çevirir (`CarPlayFeature` telefon navigasyonunu import etmez, CLAUDE.md 5.3).
public enum CarPlayStopPrompt: Equatable, Sendable {
    /// Şarj durağına varıldı: "Şarja başla" / "Durağı atla".
    case arrivedAtCharger(stopIndex: Int, name: String, chargeMinutes: Int?)
    /// Şarj sürüyor: "Şarj bitti", ardından batarya listesi; `plannedBattery` listenin ilk satırı.
    case charging(stopIndex: Int, name: String, plannedBattery: Int?)
    /// Batarya soruluyor: "Seç" listeyi açar; `departed` ise sürücü duraktan düğmeye basmadan ayrıldı.
    case batteryCheck(stopIndex: Int, departed: Bool, suggestedBattery: Int)
    /// Yeni plan önerisi: "Uygula" / "Şimdi değil".
    case proposal(planID: RoutePlan.ID, arrival: Date?, deltaMinutes: Int?, chargeStops: Int)
    /// Hedefe varıldı: "Yolculuğu bitir".
    case arrivedAtDestination(name: String?)

    /// Aynı karar mı: değeri değişse de (ör. telefonda düzeltilen batarya) uyarı yeniden çıkmaz, yalnızca metni
    /// güncellenir.
    public var identity: String {
        switch self {
        case .arrivedAtCharger(let index, _, _): "charger-\(index)"
        case .charging(let index, _, _): "charging-\(index)"
        case .batteryCheck(let index, let departed, _): "battery-\(index)-\(departed)"
        case .proposal(let planID, _, _, _): "proposal-\(planID.rawValue)"
        case .arrivedAtDestination: "destination"
        }
    }
}

/// Araçta verilen kararlar; uygulama katmanı telefondaki navigasyonun aynı işlevlerine bağlar.
public struct CarPlayStopActions {
    public let startCharging: () -> Void
    public let skipStop: () -> Void
    public let finishCharging: (Int) -> Void
    public let confirmBattery: (Int) -> Void
    public let dismissBatteryCheck: () -> Void
    public let applyProposal: () -> Void
    public let dismissProposal: () -> Void
    public let finishTrip: () -> Void

    public init(
        startCharging: @escaping () -> Void,
        skipStop: @escaping () -> Void,
        finishCharging: @escaping (Int) -> Void,
        confirmBattery: @escaping (Int) -> Void,
        dismissBatteryCheck: @escaping () -> Void,
        applyProposal: @escaping () -> Void,
        dismissProposal: @escaping () -> Void,
        finishTrip: @escaping () -> Void
    ) {
        self.startCharging = startCharging
        self.skipStop = skipStop
        self.finishCharging = finishCharging
        self.confirmBattery = confirmBattery
        self.dismissBatteryCheck = dismissBatteryCheck
        self.applyProposal = applyProposal
        self.dismissProposal = dismissProposal
        self.finishTrip = finishTrip
    }
}

/// Bataryanın araçta seçildiği liste: satırlar ve seçilince yapılacak iş.
public struct CarPlayBatteryChoice {
    /// Yüzdeler; ilk satır önerilen değerse `suggestionNote` onun notudur ("Planlanan" / "Tahmini").
    public let options: [Int]
    public let suggestionNote: String?
    public let pick: (Int) -> Void
}

extension CarPlayStopActions {
    /// Uyarıdaki düğmenin işi. Batarya gereken kararda ("Şarj bitti", "Seç") liste döner; seçim `pick` ile verilir.
    public func perform(
        _ action: CarPlayPromptContent.Action, for prompt: CarPlayStopPrompt?
    ) -> CarPlayBatteryChoice? {
        switch action {
        case .startCharging: startCharging()
        case .skipStop: skipStop()
        case .chooseChargedBattery, .chooseCheckedBattery: return batteryChoice(for: prompt)
        case .dismissBatteryCheck: dismissBatteryCheck()
        case .applyProposal: applyProposal()
        case .dismissProposal: dismissProposal()
        case .finishTrip: finishTrip()
        }
        return nil
    }

    private func batteryChoice(for prompt: CarPlayStopPrompt?) -> CarPlayBatteryChoice? {
        switch prompt {
        case .charging(_, _, let planned):
            CarPlayBatteryChoice(
                options: CarPlayBatteryOptions.options(suggested: planned, steps: CarPlayBatteryOptions.chargedSteps),
                suggestionNote: planned.map { _ in CarPlayPromptContent.text("carplay.battery.planned") },
                pick: finishCharging)
        case .batteryCheck(_, _, let suggested):
            CarPlayBatteryChoice(
                options: CarPlayBatteryOptions.options(suggested: suggested, steps: CarPlayBatteryOptions.checkSteps),
                suggestionNote: CarPlayPromptContent.text("carplay.battery.estimated"), pick: confirmBattery)
        default:
            nil
        }
    }
}
