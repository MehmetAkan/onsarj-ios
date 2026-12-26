import CarPlayFeature
import NavigationFeature

/// Araç ekranının durak kararlarını telefondaki navigasyona bağlar. `CarPlayFeature` telefon navigasyonunu import
/// etmez (CLAUDE.md 5.3); iki tarafın tipleri burada, uygulama katmanında eşlenir. Araç sahnesi ve Debug'daki araç
/// önizlemesi aynı köprüyü kullanır.
extension CarPlayStopPrompt {
    /// Telefondaki kararın araçtaki karşılığı.
    init(_ decision: NavigationDecision) {
        switch decision {
        case .arrivedAtCharger(let index, let name, let minutes):
            self = .arrivedAtCharger(stopIndex: index, name: name, chargeMinutes: minutes)
        case .charging(let index, let name, let percent):
            self = .charging(stopIndex: index, name: name, plannedBattery: percent)
        case .batteryCheck(let index, let departed, let percent):
            self = .batteryCheck(stopIndex: index, departed: departed, suggestedBattery: percent)
        case .proposal(let planID, let arrival, let delta, let chargeStops):
            self = .proposal(planID: planID, arrival: arrival, deltaMinutes: delta, chargeStops: chargeStops)
        case .arrivedAtDestination(let name):
            self = .arrivedAtDestination(name: name)
        }
    }
}

extension CarPlayStopActions {
    /// Araçta verilen kararlar telefondaki navigasyonun aynı işlevlerine gider; iki ekran aynı modeli kullanır.
    @MainActor
    static func phone(_ drive: DriveCoordinator) -> CarPlayStopActions {
        CarPlayStopActions(
            startCharging: { Task { await drive.screen?.startChargingFromCar() } },
            skipStop: { Task { await drive.screen?.skipStopFromCar() } },
            finishCharging: { percent in Task { await drive.screen?.finishChargingFromCar(batteryPercent: percent) } },
            confirmBattery: { percent in Task { await drive.screen?.confirmBatteryCheckFromCar(percent: percent) } },
            dismissBatteryCheck: { drive.screen?.dismissBatteryCheckFromCar() },
            applyProposal: { Task { await drive.screen?.applyProposalFromCar() } },
            dismissProposal: { drive.screen?.dismissProposalFromCar() },
            finishTrip: { Task { await drive.screen?.end() } })
    }
}
