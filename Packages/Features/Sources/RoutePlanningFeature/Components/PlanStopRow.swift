import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Durak listesinde bir durak: solda zaman çizgisinin işareti (`PlanTimelineRail`), sağda beyaz kartta başlıca
/// bilgiler (`Docs/Design/rota-duraklar-referans-1.jpg`). Satırın tamamı tek düğmedir ve VoiceOver'da tek öğedir;
/// ayrıntılar istasyon detayında veya haritadadır. Şarj durağında kartın sağ üstünde, varış saatinin yanında ⋮ ayrı
/// bir menüdür ("Haritada yakından incele", "Alternatif istasyon bul"); kartın kendi dokunması değişmez.
///
/// - **Başlangıç:** ad, sağda çıkış saati; altında çıkış yüzdesi.
/// - **Şarj durağı:** ağın adı (marka), sağda varış saati; hız şimşekleri ve güç; şarj simgesiyle "%17 – %95 · 21 dk";
///   sol altta olanak simgeleri (en çok `amenityLimit`).
/// - **Ara durak ve hedef:** ad, sağda varış saati; altında referanstan toplam süre ve mesafe, varış yüzdesi.
///
/// Ara durak ve hedefteki yüzdenin rengi ana sayfadaki batarya bandıyla aynı kuraldır
/// (`PlanSummaryCard.batteryColor`); şarj satırındaki yüzdeler renksizdir.
struct PlanStopRow: View {
    /// Şarj kartında gösterilen en çok olanak simgesi.
    static let amenityLimit = 3

    let item: PlanTimeline.Stop
    /// İstekteki başlangıç noktası; adı ve simgesi için.
    let origin: RoutePoint?
    /// Zaman çizgisinin ilk ve son durağı: çizgi işaretin üstünde veya altında biter.
    let isFirst: Bool
    let isLast: Bool
    /// Satır düğmesinin UI test kimliği.
    let accessibilityID: String
    let onSelect: () -> Void
    /// Şarj durağında ⋮ menüsü; diğer duraklarda `nil`.
    let menu: StopMenu?
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    private var stop: RoutePlanStop { item.stop }

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: Spacing.md) {
                PlanTimelineRail(marker: marker, hasLineAbove: !isFirst, hasLineBelow: !isLast)
                content
                    .padding(Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
                    .padding(.vertical, Spacing.xs)
            }
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(accessibilityID)
        .overlay(alignment: .topTrailing) {
            if let menu {
                menuButton(menu)
            }
        }
    }

    /// ⋮: kartın sağ üst köşesinde, dokunma alanı `minTapTarget`; başlık satırı ona yer bırakır. Sistem menüsü açılır;
    /// öğe simgeleri `AppIcon.image`'dır (başka görünüm öğenin VoiceOver etiketini siler).
    private func menuButton(_ menu: StopMenu) -> some View {
        Menu {
            Button(action: menu.onInspect) {
                Label {
                    Text("routePlanning.stopMenu.inspect", bundle: .onsarj)
                } icon: {
                    AppIcon.inspectStop.image
                }
            }
            .accessibilityIdentifier("routePlanning.stopMenu.inspect")
            Button(action: menu.onFindAlternatives) {
                Label {
                    Text("routePlanning.stopMenu.alternatives", bundle: .onsarj)
                } icon: {
                    AppIcon.replaceStop.image
                }
            }
            .accessibilityIdentifier("routePlanning.stopMenu.alternatives")
        } label: {
            AppIcon.stopOptions
                .font(Typography.buttonSmall)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, Spacing.xs)
        .accessibilityLabel(Text("routePlanning.editStop.options", bundle: .onsarj))
        .accessibilityIdentifier("routePlanning.timeline.editStop")
    }

    private var marker: PlanTimelineRail.Marker {
        switch stop.kind {
        case .origin: .point(originIcon)
        case .charge: .charge
        case .waypoint: .point(.routeStop)
        case .destination: .point(.routeDestination)
        }
    }

    @ViewBuilder private var content: some View {
        switch stop.kind {
        case .origin:
            VStack(alignment: .leading, spacing: Spacing.xs) {
                title(PlanTimelineText.name(of: origin, locale: locale), time: stop.departureTime)
                battery(stop.departureBatteryPercent)
            }
        case .charge(let station):
            VStack(alignment: .leading, spacing: Spacing.sm) {
                title(station.network?.name ?? station.name, time: stop.arrivalTime)
                    .padding(.trailing, menu == nil ? 0 : Spacing.minTapTarget - Spacing.md)
                if let charging = stop.charging {
                    ChargingPowerLabel(
                        boltCount: charging.speed.boltCount,
                        power: PlanTimelineText.power(charging.chargerPowerKw, locale: locale),
                        speedLabel: PlanTimelineText.localized(charging.speed.timelineKey, locale: locale))
                    chargeSummary(charging)
                    if !charging.amenities.isEmpty {
                        AmenityIcons(charging.amenities.prefix(Self.amenityLimit).map(\.timelineIcon))
                    }
                }
            }
        case .waypoint(let point), .destination(let point):
            VStack(alignment: .leading, spacing: Spacing.xs) {
                title(PlanTimelineText.name(of: point, locale: locale), time: stop.arrivalTime)
                if let span = item.span {
                    Text(verbatim: PlanTimelineText.span(span, locale: locale))
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                battery(stop.arrivalBatteryPercent)
            }
        }
    }

    // MARK: - Parçalar

    /// Hedefler listesindeki gibi: konumsa konum simgesi, yer veya istasyonsa iğne.
    private var originIcon: AppIcon {
        guard let origin, origin.kind != .currentLocation else { return .currentLocation }
        return .routeStop
    }

    /// Ad ve sağda saat.
    private func title(_ name: String, time: Date?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            Text(verbatim: name)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let time {
                Text(verbatim: PlanTimelineText.time(time, locale: locale, timeZone: timeZone))
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    /// Şarj simgesi, "%17 – %95 · 21 dk" (renksiz).
    private func chargeSummary(_ charging: RoutePlanCharging) -> some View {
        let percent = { (value: Int?) in value.map { PlanFormat.percent($0, locale: locale) } ?? "" }
        let duration = PlanFormat.duration(minutes: charging.chargeMinutes, locale: locale)
        return HStack(spacing: Spacing.xs) {
            AppIcon.planCharging
            Text(
                verbatim: PlanTimelineText.format(
                    "routePlanning.timeline.chargeSummary", locale: locale, percent(stop.arrivalBatteryPercent),
                    percent(stop.departureBatteryPercent), duration)
            )
            .font(Typography.numeric)
        }
        .foregroundStyle(Theme.textPrimary)
    }

    @ViewBuilder private func battery(_ value: Int?) -> some View {
        if let value {
            HStack(spacing: Spacing.xs) {
                AppIcon.planBattery
                    .foregroundStyle(Theme.textSecondary)
                Text(verbatim: PlanFormat.percent(value, locale: locale))
                    .font(Typography.numeric.weight(.semibold))
                    .foregroundStyle(PlanSummaryCard.batteryColor(value))
            }
            .font(Typography.secondary)
        }
    }

    // MARK: - VoiceOver

    /// "Şarj durağı, SHARZ, Büyükalan Köyü Yolu, 120 kW, varış 18:00, varışta %17, çıkışta %63, 21 dk şarj".
    private var accessibilityText: String {
        let text = { (key: String, value: String?) in
            value.map { PlanTimelineText.format(key, locale: locale, $0) }
        }
        let time = { (date: Date?) in date.map { PlanTimelineText.time($0, locale: locale, timeZone: timeZone) } }
        let percent = { (value: Int?) in value.map { PlanFormat.percent($0, locale: locale) } }
        let kind = { (key: String) in PlanTimelineText.localized("routePlanning.timeline.kind.\(key)", locale: locale) }
        let parts: [String?]
        switch stop.kind {
        case .origin:
            parts = [
                kind("origin"), PlanTimelineText.name(of: origin, locale: locale),
                text("routePlanning.timeline.departure", time(stop.departureTime)),
                text("routePlanning.timeline.battery", percent(stop.departureBatteryPercent)),
            ]
        case .charge(let station):
            parts = [
                kind("charge"), station.network?.name, station.name,
                stop.charging.map { PlanTimelineText.power($0.chargerPowerKw, locale: locale) },
                text("routePlanning.timeline.arrival", time(stop.arrivalTime)),
                text("routePlanning.timeline.batteryOnArrival", percent(stop.arrivalBatteryPercent)),
                text("routePlanning.timeline.batteryOnDeparture", percent(stop.departureBatteryPercent)),
                text(
                    "routePlanning.timeline.chargeDuration",
                    stop.charging.map { PlanFormat.duration(minutes: $0.chargeMinutes, locale: locale) }),
            ]
        case .waypoint(let point), .destination(let point):
            parts = [
                kind(stop.isDestination ? "destination" : "waypoint"), PlanTimelineText.name(of: point, locale: locale),
                text("routePlanning.timeline.arrival", time(stop.arrivalTime)),
                item.span.map { PlanTimelineText.span($0, locale: locale) },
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

/// Şarj durağı kartındaki ⋮ menüsünün eylemleri.
struct StopMenu {
    /// "Haritada yakından incele": "Haritada plan" bu durakta açılır.
    let onInspect: () -> Void
    /// "Alternatif istasyon bul": "Alternatif istasyonlar" açılır.
    let onFindAlternatives: () -> Void
}
