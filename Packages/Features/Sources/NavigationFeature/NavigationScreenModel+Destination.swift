import Foundation
import OnsarjDomain

/// **Buraya:** yer kartındaki yer yeni hedef olur. Yolculuk aynı kalır: yolda yeniden plan (`/replans`) yeni hedefle
/// (`destination`) istenir; araç, tercihler ve bu yolculukta kaçınılan istasyonlar etkin plandan sunucuda alınır.
/// Ara nokta gönderilmez. Batarya gönderilmez, sunucu tahmin eder; edemezse (`batteryRequired`) kart açık kalır,
/// sürücüye batarya sorulur (başlangıç değeri uygulamanın tahmini) ve istek bu değerle yinelenir. Sonuç "Uğra" gibi
/// öneri kartında sürücünün onayını bekler; "Uygula" ile yolculuğa uygulanır (`applied-plan`). Hesap sürerken ya da
/// plan alınamazsa navigasyon mevcut planla sürer.
extension NavigationScreenModel {
    /// Hedef bu kadar kilometreden fazla yer değiştirdiyse plan yeni hedefe gider (yolda yeniden plan hedefi korur).
    static let destinationChangeKm = 0.05

    /// "Buraya": yer yeni hedef olur, yeni plan öneri olarak sunulur.
    func goHere() async {
        guard let preview = placePreview, !preview.isPlanning else { return }
        guard let request = goHereRequest(for: preview) else {
            failPlacePlan()
            return
        }
        await requestPlacePlan(request, for: preview)
    }

    /// Sürücüye sorulan bataryayı çubuktan ayarlar; 0…100 dışı değer sınıra çekilir.
    func setPlaceBattery(_ percent: Int) {
        guard placePreview?.batteryPercent != nil else { return }
        placePreview?.batteryPercent = BatteryLevel(percent: percent).percent
    }

    /// Önerilen plan başka bir hedefe mi gidiyor ("Buraya").
    func changesDestination(_ newPlan: RoutePlan) -> Bool {
        guard let current = plan.destination?.coordinate, let next = newPlan.destination?.coordinate else {
            return false
        }
        return GeoDistance.kilometers(from: current, to: next) > Self.destinationChangeKm
    }

    /// İsteğin girdisi: güncel konum, yeni hedef ve (sorulduysa) sürücünün verdiği batarya.
    func goHereRequest(for preview: PlacePreview) -> JourneyReplanRequest? {
        guard let position = currentPosition, let coordinate = preview.point.coordinate else { return nil }
        return JourneyReplanRequest(
            journeyID: sync.journey.id, position: position,
            battery: preview.batteryPercent.map { BatteryLevel(percent: $0) }, via: [],
            destination: JourneyReplanRequest.Waypoint(coordinate: coordinate, name: preview.point.displayName))
    }

    /// Sunucu bataryayı tahmin edemedi: kart açık kalır, batarya sorulur. Başlangıç değeri bulunulan bacaktaki
    /// tahmin, o yoksa planın çıkış bataryasıdır; ikisi de yoksa plan alınamamış sayılır.
    func askBattery() {
        guard let percent = estimatedBatteryPercent else {
            failPlacePlan()
            return
        }
        placePreview?.isPlanning = false
        placePreview?.batteryPercent = percent
    }

    /// Sürücüye sorulan bataryanın başlangıç değeri: bulunulan bacaktaki tahmin, o yoksa planın çıkış bataryası.
    var estimatedBatteryPercent: Int? {
        let status = session.status
        let estimate = ReplanInput.estimatedBattery(
            stops: plan.stops, nextStopIndex: status.nextStopIndex,
            distanceToNextStopMeters: status.distanceToNextStopMeters)?
            .percent
        return estimate ?? plan.stops.first?.departureBatteryPercent
    }
}
