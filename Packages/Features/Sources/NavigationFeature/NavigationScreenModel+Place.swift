import DesignSystem
import Foundation
import OnsarjDomain

/// Navigasyon sürerken menüden (Kaydedilenler, Arama) seçilen yer: alt şeritte yer kartı ve "Uğra".
struct PlacePreview: Equatable {
    let point: RoutePoint
    /// "Uğra" için yeni plan hesaplanıyor.
    var isPlanning = false
}

/// **Uğra:** seçilen yer, geçilmemiş kullanıcı ara noktalarının önüne, sıradaki ara nokta olarak eklenir ve yolda
/// yeniden plan istenir (`/replans`, `via`). Plan sürücü onaylamadan değişmez: sonuç öneri kartında gösterilir
/// (`ReplanProposalCard`, "Uygula" / "Şimdiki planla devam"). Hesap sürerken navigasyon mevcut planla sürer.
/// İstek sürücüden geldiği için hata sessiz değildir: kart kapanır ve "Yeni plan alınamadı" bildirimi çıkar.
/// Kart açılınca harita yere odaklanır; kart kapanınca kamera takibe döner.
extension NavigationScreenModel {
    /// Yolda yeniden planın kabul ettiği en çok ara nokta (`JourneyReplanRequest.via`).
    static let maximumWaypoints = 5

    /// Yerin kartını açar; açık bir yer kartı varsa onun yerine geçer.
    func showPlace(_ point: RoutePoint) {
        guard let coordinate = point.coordinate else { return }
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
        guard let preview = placePreview, !preview.isPlanning, canAddStop,
            let coordinate = preview.point.coordinate
        else { return }
        guard let request = addStopRequest(to: coordinate, name: preview.point.displayName) else {
            failPlacePlan()
            return
        }
        placePreview?.isPlanning = true
        let newPlan = await updater.replan(request)
        guard placePreview?.point.id == preview.point.id, placePreview?.isPlanning == true else { return }
        guard let newPlan else {
            failPlacePlan()
            return
        }
        closePlace()
        proposal = newPlan
    }

    /// İsteğin girdisi: güncel konum, bulunulan bacaktaki tahmini batarya ve yeni yerin önde olduğu ara noktalar.
    func addStopRequest(to coordinate: GeoCoordinate, name: String?) -> JourneyReplanRequest? {
        let status = session.status
        guard let position = currentPosition,
            let battery = ReplanInput.estimatedBattery(
                stops: plan.stops, nextStopIndex: status.nextStopIndex,
                distanceToNextStopMeters: status.distanceToNextStopMeters)
        else { return nil }
        let via = [JourneyReplanRequest.Waypoint(coordinate: coordinate, name: name)] + remainingWaypoints
        return JourneyReplanRequest(journeyID: sync.journey.id, position: position, battery: battery, via: via)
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
