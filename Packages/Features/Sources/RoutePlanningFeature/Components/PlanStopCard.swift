import DesignSystem
import OnsarjDomain
import SwiftUI

/// Durak listesinde bir durağın kartı (`Docs/Design/rota-duraklar-referans-1.jpg`): başlangıç, şarj durağı, ara
/// durak veya hedef. Kartın tamamı tek düğmedir ve VoiceOver'da tek öğedir.
///
/// Şarj kartının güç, müsaitlik ve olanak parçaları istasyon detayındakilerle aynı bileşenlerdir
/// (`ChargingPowerLabel`, `AvailabilityLabel`, `AmenityIcons`). Yüzdelerin rengi ana sayfadaki batarya bandıyla aynı
/// kuraldır (`PlanSummaryCard.batteryColor`).
struct PlanStopCard: View {
    /// Şarj kartında gösterilen en çok olanak simgesi.
    static let amenityLimit = 2

    let item: PlanTimeline.Stop
    /// İstekteki başlangıç noktası; adı ve simgesi için.
    let origin: RoutePoint?
    let onSelect: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    private var stop: RoutePlanStop { item.stop }

    var body: some View {
        Button(action: onSelect) {
            content
                .padding(Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
                .contentShape(RoundedRectangle(cornerRadius: Radius.card))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var content: some View {
        switch stop.kind {
        case .origin:
            VStack(alignment: .leading, spacing: Spacing.md) {
                title(originIcon, PlanTimelineText.name(of: origin, locale: locale), time: nil)
                battery(stop.departureBatteryPercent)
            }
        case .charge(let station):
            if let charging = stop.charging {
                charge(station, charging)
            }
        case .waypoint(let point):
            pointCard(.routeStop, point)
        case .destination(let point):
            pointCard(.routeDestination, point)
        }
    }

    // MARK: - Kart türleri

    private func charge(_ station: Station, _ charging: RoutePlanCharging) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            chargeHeader(charging)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(verbatim: station.network.name)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: station.name)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            chargeFooter(charging)
        }
    }

    /// Hız ve güç, müsaitlik; sağda varış saati.
    private func chargeHeader(_ charging: RoutePlanCharging) -> some View {
        HStack(spacing: Spacing.lg) {
            ChargingPowerLabel(
                boltCount: charging.speed.boltCount,
                power: PlanTimelineText.power(charging.chargerPowerKw, locale: locale),
                speedLabel: PlanTimelineText.localized(charging.speed.timelineKey, locale: locale))
            AvailabilityLabel(
                color: charging.availability.timelineColor,
                text: PlanTimelineText.ratio(charging, locale: locale),
                accessibilityText: PlanTimelineText.ratioAccessibility(charging, locale: locale))
            Spacer(minLength: 0)
            arrivalTime
        }
    }

    /// Yüzdeler ve şarj süresi; sağda puan (varsa) ve olanaklar.
    private func chargeFooter(_ charging: RoutePlanCharging) -> some View {
        HStack(spacing: Spacing.sm) {
            chargeSummary(charging)
            Spacer(minLength: 0)
            if let rating = charging.rating {
                HStack(spacing: Spacing.xs) {
                    AppIcon.rating
                    Text(verbatim: PlanTimelineText.rating(rating, locale: locale))
                }
                .font(Typography.numeric)
                .foregroundStyle(Theme.textPrimary)
            }
            AmenityIcons(charging.amenities.prefix(Self.amenityLimit).map(\.timelineIcon))
        }
    }

    /// Şarj simgesi, "%17 → %63 · 21 dk".
    private func chargeSummary(_ charging: RoutePlanCharging) -> some View {
        HStack(spacing: Spacing.xs) {
            AppIcon.planCharging
                .foregroundStyle(Theme.textPrimary)
            Text(chargeText(charging))
                .font(Typography.numeric)
                .foregroundStyle(Theme.textPrimary)
        }
    }

    /// Yüzdeler batarya bandının rengiyle, süre birincil renkte.
    private func chargeText(_ charging: RoutePlanCharging) -> AttributedString {
        let arrival = percent(stop.arrivalBatteryPercent)
        let departure = percent(stop.departureBatteryPercent)
        let duration = PlanFormat.duration(minutes: charging.chargeMinutes, locale: locale)
        var text = AttributedString(
            PlanTimelineText.format(
                "routePlanning.timeline.chargeSummary", locale: locale, arrival.text, departure.text, duration))
        var searchStart = text.startIndex
        for part in [arrival, departure] where !part.text.isEmpty {
            guard let range = text[searchStart...].range(of: part.text) else { continue }
            text[range].foregroundColor = part.color
            searchStart = range.upperBound
        }
        return text
    }

    private func pointCard(_ icon: AppIcon, _ point: RoutePoint) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            title(icon, PlanTimelineText.name(of: point, locale: locale), time: stop.arrivalTime)
            if let span = item.span {
                HStack(spacing: Spacing.xs) {
                    AppIcon.time
                    Text(verbatim: PlanTimelineText.span(span, locale: locale))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
            }
            battery(stop.arrivalBatteryPercent)
        }
    }

    // MARK: - Parçalar

    /// Hedefler listesindeki gibi: konumsa konum simgesi, yer veya istasyonsa iğne.
    private var originIcon: AppIcon {
        guard let origin, origin.kind != .currentLocation else { return .currentLocation }
        return .routeStop
    }

    /// Simge, ad ve sağda varış saati.
    private func title(_ icon: AppIcon, _ name: String, time: Date?) -> some View {
        HStack(spacing: Spacing.sm) {
            icon
                .font(Typography.body)
                .foregroundStyle(Theme.textPrimary)
            Text(verbatim: name)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if time != nil {
                arrivalTime
            }
        }
    }

    @ViewBuilder private var arrivalTime: some View {
        if let time = stop.arrivalTime {
            Text(verbatim: PlanTimelineText.time(time, locale: locale, timeZone: timeZone))
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    @ViewBuilder private func battery(_ value: Int?) -> some View {
        if let value {
            HStack(spacing: Spacing.xs) {
                AppIcon.planBattery
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: PlanFormat.percent(value, locale: locale))
                    .font(Typography.numeric.weight(.semibold))
                    .foregroundStyle(PlanSummaryCard.batteryColor(value))
            }
            .font(Typography.body)
        }
    }

    private func percent(_ value: Int?) -> (text: String, color: Color) {
        guard let value else { return ("", Theme.textPrimary) }
        return (PlanFormat.percent(value, locale: locale), PlanSummaryCard.batteryColor(value))
    }

    // MARK: - VoiceOver

    /// "Şarj durağı, SHARZ, Büyükalan Köyü Yolu, varış 18:00, varışta %17, çıkışta %63, 21 dk şarj".
    private var accessibilityText: String {
        let text = { (key: String, value: String?) in
            value.map { PlanTimelineText.format(key, locale: locale, $0) }
        }
        let arrival = text(
            "routePlanning.timeline.arrival",
            stop.arrivalTime.map {
                PlanTimelineText.time($0, locale: locale, timeZone: timeZone)
            })
        let percent = { (value: Int?) in value.map { PlanFormat.percent($0, locale: locale) } }
        let kind = { (key: String) in PlanTimelineText.localized("routePlanning.timeline.kind.\(key)", locale: locale) }
        let parts: [String?]
        switch stop.kind {
        case .origin:
            parts = [
                kind("origin"), PlanTimelineText.name(of: origin, locale: locale),
                text("routePlanning.timeline.battery", percent(stop.departureBatteryPercent)),
            ]
        case .charge(let station):
            parts = [
                kind("charge"), station.network.name, station.name, arrival,
                text("routePlanning.timeline.batteryOnArrival", percent(stop.arrivalBatteryPercent)),
                text("routePlanning.timeline.batteryOnDeparture", percent(stop.departureBatteryPercent)),
                text(
                    "routePlanning.timeline.chargeDuration",
                    stop.charging.map { PlanFormat.duration(minutes: $0.chargeMinutes, locale: locale) }),
            ]
        case .waypoint(let point), .destination(let point):
            parts = [
                kind(stop.isDestination ? "destination" : "waypoint"), PlanTimelineText.name(of: point, locale: locale),
                arrival, item.span.map { PlanTimelineText.span($0, locale: locale) },
                text("routePlanning.timeline.battery", percent(stop.arrivalBatteryPercent)),
            ]
        }
        return PlanTimelineText.joined(parts)
    }
}

extension RoutePlanStop {
    fileprivate var isDestination: Bool {
        if case .destination = kind { true } else { false }
    }
}
