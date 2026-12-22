import Foundation
import OnsarjDomain

/// **Buraya:** yer kartındaki yer yeni hedef olur. Bulunulan konumdan, tahmini bataryayla ve etkin planın aracı ve
/// tercihleriyle (`RoutePlan.basis`) yeni plan istenir; sonuç "Uğra" gibi öneri kartında sürücünün onayını bekler.
/// "Uygula" ile önce yeni yolculuk oluşturulur, sonra eskisi iptal edilir (`switchDestination`); bu sıra yeni
/// yolculuk alınamazsa eski navigasyonun sürmesini sağlar. Hesap sürerken navigasyon mevcut planla sürer.
extension NavigationScreenModel {
    /// Hedef bu kadar kilometreden fazla yer değiştirdiyse plan yeni hedefe gider (yolda yeniden plan hedefi korur).
    static let destinationChangeKm = 0.05

    /// "Buraya" sunulabilir mi: kaynak var ve plan garaj aracıyla yapılmış.
    var canChangeDestination: Bool {
        destinations != nil && plan.basis != nil
    }

    /// "Buraya": yer yeni hedef olur, yeni plan öneri olarak sunulur.
    func goHere() async {
        guard let preview = placePreview, !preview.isPlanning, let destinations, let basis = plan.basis else {
            return
        }
        let status = session.status
        guard let position = currentPosition,
            let battery = ReplanInput.estimatedBattery(
                stops: plan.stops, nextStopIndex: status.nextStopIndex,
                distanceToNextStopMeters: status.distanceToNextStopMeters)
        else {
            failPlacePlan()
            return
        }
        placePreview?.isPlanning = true
        let destination = preview.point
        let newPlan = await updater.compute {
            try await destinations.plan(from: position, battery: battery, to: destination, basis: basis)
        }
        guard placePreview?.point.id == preview.point.id, placePreview?.isPlanning == true else { return }
        guard let newPlan else {
            failPlacePlan()
            return
        }
        closePlace()
        proposal = newPlan
    }

    /// Önerilen plan başka bir hedefe mi gidiyor ("Buraya").
    func changesDestination(_ newPlan: RoutePlan) -> Bool {
        guard let current = plan.destination?.coordinate, let next = newPlan.destination?.coordinate else {
            return false
        }
        return GeoDistance.kilometers(from: current, to: next) > Self.destinationChangeKm
    }

}
