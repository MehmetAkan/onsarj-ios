import DesignSystem
import Foundation
import OnsarjDomain

/// Navigasyon sürerken menüden (Kaydedilenler, Arama) seçilen yer: alt şeritte yer kartı ve "Uğra".
struct PlacePreview: Equatable {
    let point: RoutePoint
    /// "Uğra" ya da "Buraya" için yeni plan hesaplanıyor.
    var isPlanning = false
    /// "Buraya"da sunucu bataryayı tahmin edemedi; sürücünün verdiği (düzelttiği) değer. `nil` ise sorulmadı.
    var batteryPercent: Int?
}

/// **Uğra:** seçilen yer, geçilmemiş kullanıcı ara noktalarının önüne, sıradaki ara nokta olarak eklenir ve yolda
/// yeniden plan istenir (`/replans`, `via`). Batarya gönderilmez, sunucu tahmin eder; edemezse "Buraya"daki gibi
/// sorulur (`NavigationScreenModel+Destination`). Plan sürücü onaylamadan değişmez: sonuç öneri kartında gösterilir
/// (`ReplanProposalCard`, "Uygula" / "Şimdiki planla devam"). Hesap sürerken navigasyon mevcut planla sürer.
/// İstek sürücüden geldiği için hata sessiz değildir: kart kapanır ve "Yeni plan alınamadı" bildirimi çıkar.
/// Kart açılınca harita yere odaklanır; kart kapanınca kamera takibe döner. Öneri uygulanınca yer araması (pinler
/// ve etiket) kalkar (`appliedPlacePlans`); öneri reddedilir ya da plan alınamazsa pinler kalır, sürücü başka yer
/// seçebilir.
extension NavigationScreenModel {
    /// Yolda yeniden planın kabul ettiği en çok ara nokta (`JourneyReplanRequest.via`).
    static let maximumWaypoints = 5

    /// Yerin kartını açar; açık bir yer kartı varsa onun yerine geçer.
    func showPlace(_ point: RoutePoint) {
        guard let coordinate = point.coordinate else { return }
        dismissStop()
        chargeStops.close()
        placePreview = PlacePreview(point: point)
        camera.focus(on: coordinate)
    }

    /// Kart kapandı ("Vazgeç"); süren hesap bırakılır.
    func dismissPlace() {
        guard placePreview != nil else { return }
        if placePreview?.isPlanning == true { updater.cancel() }
        closePlace()
    }

    /// Geçilmemiş kullanıcı ara noktaları.
    var remainingWaypoints: [JourneyReplanRequest.Waypoint] {
        ReplanInput.remainingWaypoints(stops: plan.stops, fromStop: session.status.nextStopIndex)
    }

    /// Yeni bir ara nokta eklenebilir mi: ara nokta sayısı sınırın altında.
    var canAddStop: Bool {
        remainingWaypoints.count < Self.maximumWaypoints
    }

    /// "Uğra": yer sıradaki ara nokta olur, yeni plan öneri olarak sunulur.
    func addStop() async {
        guard let preview = placePreview, !preview.isPlanning, canAddStop else { return }
        guard let request = addStopRequest(for: preview) else {
            failPlacePlan()
            return
        }
        await requestPlacePlan(request, for: preview)
    }

    /// İsteğin girdisi: güncel konum, yeni yerin önde olduğu ara noktalar ve (sorulduysa) sürücünün verdiği batarya.
    func addStopRequest(for preview: PlacePreview) -> JourneyReplanRequest? {
        guard let position = currentPosition, let coordinate = preview.point.coordinate else { return nil }
        let via = [JourneyReplanRequest.Waypoint(coordinate: coordinate, name: preview.point.displayName)]
        return JourneyReplanRequest(
            journeyID: sync.journey.id, position: position,
            battery: preview.batteryPercent.map { BatteryLevel(percent: $0) }, via: via + remainingWaypoints)
    }

    /// Yer kartından ("Uğra", "Buraya") istenen planı hesaplatır. Batarya gönderilmediyse ve sunucu tahmin
    /// edemediyse (`batteryRequired`) kart açık kalır ve batarya sorulur; sürücü aynı düğmeyle isteği yineler.
    func requestPlacePlan(_ request: JourneyReplanRequest, for preview: PlacePreview) async {
        placePreview?.isPlanning = true
        let outcome = await updater.outcome(of: request)
        guard placePreview?.point.id == preview.point.id, placePreview?.isPlanning == true else { return }
        switch outcome {
        case .plan(let newPlan):
            closePlace()
            propose(newPlan, fromPlace: true)
        case .batteryRequired where request.battery == nil:
            askBattery()
        case .batteryRequired, .failed:
            failPlacePlan()
        }
    }

    /// Kart kapanır, kamera takibe döner.
    func closePlace() {
        placePreview = nil
        camera.recenter()
    }

    /// Yer kartından istenen plan ("Uğra", "Buraya") alınamadı: kart kapanır, bildirim çıkar.
    func failPlacePlan() {
        closePlace()
        toast = .error(NavigationText.localized("navigation.place.failed"))
    }
}
