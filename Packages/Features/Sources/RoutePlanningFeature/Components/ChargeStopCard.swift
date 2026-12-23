import DesignSystem
import OnsarjDomain
import SwiftUI

/// Planın bir şarj durağı, kart şeridinde: üstte küçük etiket ("Mevcut durak", "Şarj durağı"), ağ ve istasyon adı,
/// ortak istasyon özeti (güç, müsaitlik, olanaklar) ve varış yüzdesiyle şarj süresi ("Varış %57 · 11 dk. şarj").
/// "Alternatif istasyonlar" sayfasının ilk kartı ve "Haritada plan"daki şarj kartları.
///
/// VoiceOver'da tek öğedir; etiketi `accessibilityText`'tir. Sayfanın düğmeleri, kartı kullanan sayfada ayrı eylem
/// olarak eklenir. Kartın üstüne simge düğmeler bindiren sayfa (`PlanMapPage`) başlığın sağında `headerTrailingInset`
/// kadar yer ayırır.
struct ChargeStopCard: View {
    let stop: RoutePlanStop
    /// Kartın üstündeki küçük etiket.
    let label: String
    /// Etiket ve adların sağında, kartın üstüne binen düğmeler için ayrılan yer.
    var headerTrailingInset: CGFloat = 0
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                StopEditCardParts.label(label)
                if let station = stop.station {
                    Text(verbatim: station.network?.name ?? station.name)
                        .font(Typography.bodyStrong)
                        .foregroundStyle(Theme.textPrimary)
                    if station.network != nil {
                        Text(verbatim: station.name)
                            .font(Typography.secondary)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            .padding(.trailing, headerTrailingInset)
            if let charging = stop.charging {
                StopEditCardParts.summary(
                    powerKw: charging.chargerPowerKw, available: charging.availableCount, total: charging.totalCount,
                    amenities: charging.amenities, locale: locale)
            }
            if let summary {
                Text(verbatim: summary)
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .stopEditCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// "Varış %57 · 11 dk. şarj"; yüzde veya şarj bilgisi yoksa `nil`.
    private var summary: String? {
        guard let arrival = stop.arrivalBatteryPercent, let charging = stop.charging else { return nil }
        return PlanTimelineText.format(
            "routePlanning.editStop.currentSummary", locale: locale, PlanFormat.percent(arrival, locale: locale),
            PlanFormat.duration(minutes: charging.chargeMinutes, locale: locale))
    }

    private var accessibilityText: String {
        PlanTimelineText.joined([
            label,
            stop.station?.name,
            stop.charging.map { PlanTimelineText.power($0.chargerPowerKw, locale: locale) },
            stop.charging.map {
                StopEditText.ratioAccessibility(available: $0.availableCount, total: $0.totalCount, locale: locale)
            },
            summary,
        ])
    }
}
