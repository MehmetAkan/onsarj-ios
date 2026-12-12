import DesignSystem
import OnsarjDomain
import SwiftUI

/// Seçili alternatifin durak listesi: solda duraklar dikey çizgiyle bağlı noktalar (`PlanTimelineRail`), aralarında
/// bacak süresi ve mesafesi; sağda her durağın başlıca bilgileri (`PlanStopRow`). Kaydırma kabı plan sonucu
/// sayfasındadır.
///
/// Şarj durağına dokunmak `onSelect`'i şarj durağıyla, diğerleri kendi duraklarıyla çağırır; ne yapılacağına
/// (istasyon detayı veya haritada o noktaya gitme) sayfa karar verir. Şarj durağının ⋮ menüsü `onInspectStop`'u
/// veya `onFindAlternatives`'i durağın plandaki sırasıyla çağırır.
struct PlanTimelineView: View {
    let plan: RoutePlan
    let origin: RoutePoint?
    let onSelect: (RoutePlanStop) -> Void
    let onInspectStop: (Int) -> Void
    let onFindAlternatives: (Int) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(PlanTimeline(plan: plan).rows) { row in
                switch row {
                case .leg(let leg):
                    legRow(leg)
                case .stop(let item):
                    PlanStopRow(
                        item: item, origin: origin, isFirst: item.stop.id == plan.stops.first?.id,
                        isLast: item.stop.id == plan.stops.last?.id, accessibilityID: identifier(for: item.stop),
                        onSelect: { onSelect(item.stop) }, menu: menu(for: item.stop))
                }
            }
        }
    }

    /// Yalnızca şarj durağında ⋮.
    private func menu(for stop: RoutePlanStop) -> StopMenu? {
        guard stop.isCharge, let index = plan.stops.firstIndex(where: { $0.id == stop.id }) else { return nil }
        return StopMenu(onInspect: { onInspectStop(index) }, onFindAlternatives: { onFindAlternatives(index) })
    }

    /// Çizginin yanında "1 sa 51 dk · 132 km".
    private func legRow(_ leg: PlanTimeline.Leg) -> some View {
        HStack(spacing: Spacing.md) {
            PlanTimelineRail()
            Text(verbatim: PlanTimelineText.leg(leg, locale: locale))
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("routePlanning.timeline.leg")
    }

    private func identifier(for stop: RoutePlanStop) -> String {
        switch stop.kind {
        case .origin: "routePlanning.timeline.origin"
        case .charge: "routePlanning.timeline.charge"
        case .waypoint: "routePlanning.timeline.waypoint"
        case .destination: "routePlanning.timeline.destination"
        }
    }
}
