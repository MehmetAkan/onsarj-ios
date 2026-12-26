import Foundation
import OnsarjDomain

/// Sürücünün kararını bekleyen durum: telefonda alt şeritteki kart, araç ekranında Apple'ın uyarısı. Araç ekranı bunu
/// uygulama katmanı üzerinden okur ve aynı işlevleri çağırır (`NavigationScreenModel` içindeki "Araç ekranı"
/// işlevleri). İki ekran aynı modeli kullandığından birinde verilen karar diğerindeki kartı da kapatır.
///
/// Öncelik telefondaki alt şeritle aynıdır: hedef, durak, batarya sorusu, yeni plan önerisi. Hata kartı, yer ve
/// ara durak kartları telefona özgüdür (sürücü telefonda başlatır), burada yer almaz.
public enum NavigationDecision: Equatable, Sendable {
    /// Şarj durağına varıldı: "Şarja başla" / "Durağı atla".
    case arrivedAtCharger(stopIndex: Int, name: String, chargeMinutes: Int?)
    /// Şarj sürüyor: "Şarj bitti"; `batteryPercent` onaylanacak çıkış bataryası (planın ya da sürücünün düzelttiği).
    case charging(stopIndex: Int, name: String, batteryPercent: Int?)
    /// Sürücüden batarya isteniyor; `departed` ise düğmeye basmadan duraktan ayrıldı, değilse sunucu tahmin edemedi.
    case batteryCheck(stopIndex: Int, departed: Bool, percent: Int)
    /// Yeni plan önerisi. `deltaMinutes` mevcut tahmine göre varış farkıdır; hedef değiştiyse ya da tahmin yoksa `nil`.
    case proposal(planID: RoutePlan.ID, arrival: Date?, deltaMinutes: Int?, chargeStops: Int)
    /// Hedefe varıldı: "Yolculuğu bitir".
    case arrivedAtDestination(name: String?)
}

/// **Araç ekranı:** telefondaki kartların karar ve eylemleri. Batarya araçta çubukla değil listeden seçilir; seçilen
/// değer telefondaki çubukla verilmiş gibi işlenir.
extension NavigationScreenModel {
    /// Sürücünün kararını bekleyen durum; yoksa `nil`.
    public var decision: NavigationDecision? {
        if let stop = stopDecision { return stop }
        if let check = batteryCheck {
            return .batteryCheck(
                stopIndex: check.stopIndex, departed: check.reason == .departed, percent: check.percent)
        }
        guard let proposal else { return nil }
        return .proposal(
            planID: proposal.id, arrival: proposal.destination?.arrivalTime,
            deltaMinutes: proposalDelta(proposal), chargeStops: proposal.chargeStopCount)
    }

    /// "Şarja başla".
    public func startChargingFromCar() async {
        await startCharging()
    }

    /// "Durağı atla".
    public func skipStopFromCar() async {
        await skipStop()
    }

    /// "Şarj bitti", araçta seçilen bataryayla.
    public func finishChargingFromCar(batteryPercent: Int) async {
        setBattery(batteryPercent)
        await finishCharging()
    }

    /// Batarya sorusu araçta yanıtlandı: seçilen değer kaydedilir, yeni plan önerisi istenir.
    public func confirmBatteryCheckFromCar(percent: Int) async {
        setCheckedBattery(percent)
        await confirmBatteryCheck()
    }

    /// Batarya sorusu araçta geçildi.
    public func dismissBatteryCheckFromCar() {
        dismissBatteryCheck()
    }

    /// Yeni plan araçta uygulandı.
    public func applyProposalFromCar() async {
        await applyProposal()
    }

    /// Yeni plan araçta reddedildi; mevcut planla sürülür.
    public func dismissProposalFromCar() {
        dismissProposal()
    }

    private var stopDecision: NavigationDecision? {
        switch stopCard {
        case nil: nil
        case .arrivedAtDestination(let name): .arrivedAtDestination(name: name)
        case .arrivedAtCharger(let name, let minutes):
            stopState.index.map { .arrivedAtCharger(stopIndex: $0, name: name, chargeMinutes: minutes) }
        case .charging(let name, let percent):
            stopState.index.map { .charging(stopIndex: $0, name: name, batteryPercent: percent) }
        }
    }

    /// Önerinin mevcut tahmine göre varış farkı (telefondaki öneri kartıyla aynı hesap).
    private func proposalDelta(_ proposal: RoutePlan) -> Int? {
        let summary = NavigationSummary(status: session.status, stops: stops, forecast: liveForecast, now: .now)
        guard !changesDestination(proposal), let arrival = proposal.destination?.arrivalTime,
            let current = summary.arrival
        else { return nil }
        return ReplanProposalCard.deltaMinutes(from: current, to: arrival)
    }
}

extension NavigationScreenModel.StopState {
    /// Durağın sırası; durakta değilken `nil`.
    var index: Int? {
        switch self {
        case .none: nil
        case .arrivedAtCharger(let index), .charging(let index): index
        }
    }
}
