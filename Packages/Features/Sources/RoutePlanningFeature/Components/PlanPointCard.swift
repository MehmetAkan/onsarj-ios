import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Haritada plan"da başlangıç, ara durak veya hedef kartı: üstte türü ("Başlangıç", "Ara durak", "Hedef"), adı,
/// saati ("Çıkış 08:00", "Varış 18:30"), ara durak ve hedefte referanstan toplam süre ve mesafe, batarya yüzdesi.
/// Yüzdenin rengi durak listesiyle aynı kuraldır (`PlanSummaryCard.batteryColor`).
///
/// VoiceOver'da tek öğedir.
struct PlanPointCard: View {
    let item: PlanTimeline.Stop
    /// İstekteki başlangıç noktası; başlangıç kartının adı.
    let origin: RoutePoint?
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    private var stop: RoutePlanStop { item.stop }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                StopEditCardParts.label(kind)
                Text(verbatim: name)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                if let time {
                    Text(verbatim: time)
                        .font(Typography.numeric)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            if let span = item.span {
                Text(verbatim: PlanTimelineText.span(span, locale: locale))
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            if let battery {
                HStack(spacing: Spacing.xs) {
                    AppIcon.planBattery
                        .foregroundStyle(Theme.textSecondary)
                    Text(verbatim: PlanFormat.percent(battery, locale: locale))
                        .font(Typography.numeric.weight(.semibold))
                        .foregroundStyle(PlanSummaryCard.batteryColor(battery))
                }
                .font(Typography.secondary)
            }
        }
        .stopEditCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var kind: String {
        let key =
            switch stop.kind {
            case .origin: "routePlanning.timeline.kind.origin"
            case .charge: "routePlanning.timeline.kind.charge"
            case .waypoint: "routePlanning.timeline.kind.waypoint"
            case .destination: "routePlanning.timeline.kind.destination"
            }
        return PlanTimelineText.localized(key, locale: locale)
    }

    private var name: String {
        switch stop.kind {
        case .origin: PlanTimelineText.name(of: origin, locale: locale)
        case .waypoint(let point), .destination(let point): PlanTimelineText.name(of: point, locale: locale)
        case .charge(let station): station.name
        }
    }

    /// Başlangıçta çıkış, diğerlerinde varış saati; saat yoksa `nil`.
    private var time: String? {
        let isOrigin = stop.kind == .origin
        guard let date = isOrigin ? stop.departureTime : stop.arrivalTime else { return nil }
        return PlanTimelineText.format(
            isOrigin ? "routePlanning.planMap.departure" : "routePlanning.planMap.arrival", locale: locale,
            PlanTimelineText.time(date, locale: locale, timeZone: timeZone))
    }

    /// Başlangıçta çıkış, diğerlerinde varış yüzdesi.
    private var battery: Int? {
        stop.kind == .origin ? stop.departureBatteryPercent : stop.arrivalBatteryPercent
    }

    private var accessibilityText: String {
        PlanTimelineText.joined([
            kind, name, time, item.span.map { PlanTimelineText.span($0, locale: locale) },
            battery.map {
                PlanTimelineText.format(
                    "routePlanning.timeline.battery", locale: locale, PlanFormat.percent($0, locale: locale))
            },
        ])
    }
}
