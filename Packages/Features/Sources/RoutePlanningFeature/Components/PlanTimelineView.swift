import DesignSystem
import OnsarjDomain
import SwiftUI

/// Seçili alternatifin durak listesi (`Docs/Design/rota-duraklar-referans-1.jpg`, `-2.jpg`): kartlar, aralarında
/// bacak satırları ve gün değişince "Gün N" ayracı (`PlanTimeline`). Kaydırma kabı plan sonucu sayfasındadır.
///
/// Şarj kartına dokunmak `onSelect`'i şarj durağıyla, diğer kartlar kendi duraklarıyla çağırır; ne yapılacağına
/// (istasyon detayı veya haritada o noktaya gitme) sayfa karar verir.
struct PlanTimelineView: View {
    let plan: RoutePlan
    let origin: RoutePoint?
    let onSelect: (RoutePlanStop) -> Void
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone
    @Environment(\.locale) private var locale

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(timeline.rows) { row in
                switch row {
                case .day(let index):
                    dayHeader(index)
                case .leg(let leg):
                    Text(verbatim: PlanTimelineText.leg(leg, locale: locale))
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, Spacing.lg)
                        .accessibilityIdentifier("routePlanning.timeline.leg")
                case .stop(let item):
                    PlanStopCard(item: item, origin: origin) { onSelect(item.stop) }
                        .accessibilityIdentifier(identifier(for: item.stop))
                }
            }
        }
    }

    private var timeline: PlanTimeline {
        var calendar = calendar
        calendar.timeZone = timeZone
        return PlanTimeline(plan: plan, calendar: calendar)
    }

    /// "Gün 2" ve ince çizgi.
    private func dayHeader(_ index: Int) -> some View {
        HStack(spacing: Spacing.md) {
            Text(verbatim: PlanTimelineText.day(index, locale: locale))
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            // Yatay Stack içinde `Divider` dikey çizilir; dikey kap yatay çizgi verir.
            VStack {
                Divider().overlay(Theme.borderSubtle)
            }
            .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.top, Spacing.lg)
        .padding(.bottom, Spacing.xs)
        .accessibilityIdentifier("routePlanning.timeline.day")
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
