import Foundation
import Observation
import OnsarjDomain

/// "Haritada plan" sayfasının durumu: seçili planın durakları kart kart gezilir.
///
/// Kartlar planın durakları sırasıyladır: başlangıç, şarj durakları, ara duraklar ve hedef. Sayfa bir duraktan
/// başlayarak açılır (plan sonucundaki "Haritada gör" ilk duraktan, ⋮ menüsündeki "Haritada yakından incele" ve
/// haritada uzun basma o şarj durağından). Seçili kart harita ile kart şeridinin ortak kaynağıdır: haritada bir şarj
/// durağına dokunmak da kartı seçer. Seçim yalnızca görünümü değiştirir, planı değiştirmez.
///
/// Plan, sayfa açıldığı andaki seçili plandır; sayfa açıkken plan yeniden istenmez.
@MainActor
@Observable
final class PlanMapModel {
    let plan: RoutePlan
    private(set) var selectedStopID: RoutePlanStop.ID?

    /// - Parameters:
    ///   - plan: Gezilen plan.
    ///   - stopIndex: Açılışta seçili durağın plandaki sırası; planda yoksa ilk durak.
    init(plan: RoutePlan, startingAt stopIndex: Int = 0) {
        self.plan = plan
        selectedStopID = plan.stops.indices.contains(stopIndex) ? plan.stops[stopIndex].id : plan.stops.first?.id
    }

    var stops: [RoutePlanStop] {
        plan.stops
    }

    /// Seçili durağın plandaki sırası.
    var selectedIndex: Int {
        plan.stops.firstIndex { $0.id == selectedStopID } ?? 0
    }

    var selectedStop: RoutePlanStop? {
        plan.stops.first { $0.id == selectedStopID }
    }

    /// Seçili kart bir şarj durağıysa sırası; kaçınma onayı bu durağa uygulanır.
    var selectedChargeIndex: Int? {
        guard let selectedStop, selectedStop.isCharge else { return nil }
        return selectedIndex
    }

    /// Kartı seçer (kaydırma veya sayfa göstergesi); planda olmayan durak yok sayılır.
    func select(_ id: RoutePlanStop.ID) {
        guard plan.stops.contains(where: { $0.id == id }) else { return }
        selectedStopID = id
    }

    /// Haritada dokunulan şarj durağının kartını seçer; planda değilse bir şey yapılmaz.
    func selectStation(_ id: Station.ID) {
        guard let stop = plan.stops.first(where: { $0.station?.id == id }) else { return }
        selectedStopID = stop.id
    }
}
