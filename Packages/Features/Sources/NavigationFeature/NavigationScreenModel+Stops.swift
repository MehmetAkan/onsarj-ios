import Foundation
import NavigationEngine
import OnsarjDomain

/// Haritada dokunulan kullanıcı ara durağı: alt şeritte durak kartı ve "Rotadan çıkar".
struct RouteStopPreview: Equatable {
    /// Durağın `NavigationRequest.stops` sırası (planın durakları, başlangıç hariç).
    let stopIndex: Int
    /// Haritadaki numarası: geçilmemiş ara duraklar arasındaki sırası.
    let number: Int
    let point: RoutePoint
    let coordinate: GeoCoordinate
    /// Durağın çıkarıldığı yeni plan hesaplanıyor.
    var isPlanning = false
    /// Sunucu bataryayı tahmin edemedi; sürücünün verdiği (düzelttiği) değer. `nil` ise sorulmadı.
    var batteryPercent: Int?
}

/// **Rotadan çıkar:** haritada numaralı ara durağa dokununca durak kartı açılır. "Rotadan çıkar" yolda yeniden plan
/// ister (`/replans`): `via` geçilmemiş kullanıcı ara noktalarıdır, çıkarılan durak hariç; son ara durak çıkarılınca
/// `via` boştur ve gönderilmez (`JourneyReplanDTO`). Batarya gönderilmez, sunucu tahmin eder; edemezse "Uğra"daki gibi
/// kart bataryayı sorar. Plan sürücü onaylamadan değişmez: sonuç öneri kartında gösterilir (`ReplanProposalCard`,
/// "Uygula" onaydır). Hesap sürerken navigasyon mevcut planla sürer; plan alınamazsa kart kapanır ve "Yeni plan
/// alınamadı" bildirimi çıkar. Kart açılınca harita durağa odaklanır, kapanınca kamera takibe döner. Yer kartıyla
/// durak kartı aynı anda açık olmaz.
extension NavigationScreenModel {
    /// Numaralı durağın kartını açar; durak geçildiyse ya da planın şarj durağıysa bir şey yapmaz.
    func showStop(_ stopIndex: Int) {
        guard let marker = session.stopMarkers.first(where: { $0.stopIndex == stopIndex }),
            case .waypoint(let number) = marker.kind,
            let stop = plan.stops[safe: stopIndex + 1], case .waypoint(let point) = stop.kind
        else { return }
        dismissPlace()
        chargeStops.close()
        selectedStop = RouteStopPreview(
            stopIndex: stopIndex, number: number, point: point, coordinate: stop.coordinate)
        camera.focus(on: stop.coordinate)
    }

    /// Kart kapandı ("Vazgeç"); süren hesap bırakılır.
    func dismissStop() {
        guard selectedStop != nil else { return }
        if selectedStop?.isPlanning == true { updater.cancel() }
        closeStop()
    }

    /// Kartın durağı geçildiyse (ya da plan değiştiyse) kart kapanır; süren hesap bırakılır.
    func closePassedStop() {
        guard let stop = selectedStop,
            !session.stopMarkers.contains(where: { $0.stopIndex == stop.stopIndex && $0.kind != .charge })
        else { return }
        dismissStop()
    }

    /// "Rotadan çıkar": durak çıkarılmış yeni plan öneri olarak sunulur.
    func removeStop() async {
        guard let preview = selectedStop, !preview.isPlanning else { return }
        guard let request = removeStopRequest(for: preview) else {
            failStopRemoval()
            return
        }
        selectedStop?.isPlanning = true
        let outcome = await updater.outcome(of: request)
        guard selectedStop?.stopIndex == preview.stopIndex, selectedStop?.isPlanning == true else { return }
        switch outcome {
        case .plan(let newPlan):
            closeStop()
            propose(newPlan)
        case .batteryRequired where request.battery == nil:
            guard let percent = estimatedBatteryPercent else {
                failStopRemoval()
                return
            }
            selectedStop?.isPlanning = false
            selectedStop?.batteryPercent = percent
        case .batteryRequired, .failed:
            failStopRemoval()
        }
    }

    /// Sürücüye sorulan bataryayı çubuktan ayarlar; 0…100 dışı değer sınıra çekilir.
    func setStopBattery(_ percent: Int) {
        guard selectedStop?.batteryPercent != nil else { return }
        selectedStop?.batteryPercent = BatteryLevel(percent: percent).percent
    }

    /// İsteğin girdisi: güncel konum, çıkarılan durak dışındaki geçilmemiş ara noktalar ve (sorulduysa) sürücünün
    /// verdiği batarya. Durak bu arada geçildiyse `nil`.
    func removeStopRequest(for preview: RouteStopPreview) -> JourneyReplanRequest? {
        // Yönlendirme yokken (rota hesaplanırken) oturumun sıradaki durağı geçerlidir.
        let firstUnpassed = session.firstUnpassedStopIndex ?? session.status.nextStopIndex
        guard let position = currentPosition, preview.stopIndex >= firstUnpassed else { return nil }
        let via = ReplanInput.remainingWaypoints(
            stops: plan.stops, fromStop: firstUnpassed, excluding: preview.stopIndex)
        return JourneyReplanRequest(
            journeyID: sync.journey.id, position: position,
            battery: preview.batteryPercent.map { BatteryLevel(percent: $0) }, via: via)
    }

    /// Kart kapanır, kamera takibe döner.
    func closeStop() {
        selectedStop = nil
        camera.recenter()
    }

    /// Durağın çıkarıldığı plan alınamadı: kart kapanır, bildirim çıkar.
    func failStopRemoval() {
        closeStop()
        toast = .error(NavigationText.localized("navigation.place.failed"))
    }
}
