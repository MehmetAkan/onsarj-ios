import Foundation
import OnsarjDomain

/// Yolda yeniden plan isteği. Batarya yalnızca sürücü verdiyse ("Şarj bitti", batarya kartı) gönderilir; diğer
/// durumlarda sunucu son konumdan ve tahmininden kendisi hesaplar (sözleşme 1.5.0). Sunucu hesaplayamazsa
/// (`batteryRequired`):
/// - "Durağı atla": sürücüye batarya sorulur (`BatteryCheck.Reason.estimateUnavailable`), başlangıç değeri durağa
///   planlanan varış bataryası.
/// - Sapma ve rezerv uyarısı (sürücü istemedi): bir kez uygulamanın tahminiyle sessizce yinelenir; o da yoksa
///   navigasyon mevcut planla sürer.
/// Sonuç her zaman öneridir (`propose`); sürücü onaylamadan plan değişmez.
extension NavigationScreenModel {
    /// Durakta ("Durağı atla", "Şarj bitti", batarya kartı) yeni plan önerisi: sürücü o duraktadır, geçilmemiş
    /// duraklar sonrakilerdir.
    func replan(at stopIndex: Int, battery: BatteryLevel?) async {
        guard let position = currentPosition else { return }
        let via = ReplanInput.remainingWaypoints(stops: plan.stops, fromStop: stopIndex + 1)
        let request = JourneyReplanRequest(journeyID: sync.journey.id, position: position, battery: battery, via: via)
        let outcome = await updater.outcome(of: request)
        guard stopState == .none else { return }
        switch outcome {
        case .plan(let newPlan):
            propose(newPlan)
        case .batteryRequired where battery == nil:
            guard let percent = stops[safe: stopIndex]?.arrivalBatteryPercent else { return }
            batteryCheck = BatteryCheck(reason: .estimateUnavailable, stopIndex: stopIndex, percent: percent)
        case .batteryRequired, .failed:
            return
        }
    }

    /// Yolda (sapma, rezerv uyarısı) yeni plan önerisi; sürücü bir şey istemedi, hata sessizdir.
    /// - Parameter fallbackBattery: Sunucu bataryayı hesaplayamazsa gönderilecek değer; `nil` ise bulunulan bacaktaki
    ///   uygulama tahmini.
    func replanOnRoute(fallbackBattery: BatteryLevel?) async {
        let status = session.status
        guard let position = currentPosition else { return }
        let via = ReplanInput.remainingWaypoints(stops: plan.stops, fromStop: status.nextStopIndex)
        let journeyID = sync.journey.id
        var outcome = await updater.outcome(
            of: JourneyReplanRequest(journeyID: journeyID, position: position, battery: nil, via: via))
        if outcome == .batteryRequired,
            let battery = fallbackBattery
                ?? ReplanInput.estimatedBattery(
                    stops: plan.stops, nextStopIndex: status.nextStopIndex,
                    distanceToNextStopMeters: status.distanceToNextStopMeters)
        {
            outcome = await updater.outcome(
                of: JourneyReplanRequest(journeyID: journeyID, position: position, battery: battery, via: via))
        }
        guard case .plan(let newPlan) = outcome, stopState == .none else { return }
        propose(newPlan)
    }

    /// Planı öneri kartında sunar; aynı plan bir daha kendiliğinden sunulmaz (sunucunun bekleyen planı dahil).
    /// - Parameter fromPlace: Öneri yer kartından ("Uğra", "Buraya") istendi; uygulanınca yer araması kalkar.
    func propose(_ newPlan: RoutePlan, fromPlace: Bool = false) {
        live.offeredPlans.insert(newPlan.id)
        proposal = newPlan
        isPlaceProposal = fromPlace
    }

    var currentPosition: GeoCoordinate? {
        session.status.location ?? sync.journey.lastCheckpoint?.position.coordinate
    }
}
