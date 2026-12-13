import DesignSystem
import OnsarjDomain
import SwiftUI

/// "Durağı düzenle" kart şeridindeki alternatif: haritadaki numarası ("Alternatif 2"), ağ ve istasyon adı, sağ
/// üstte süre farkı ("+4 dk"; kısalıyorsa yeşil "−6 dk"), ortak istasyon özeti (güç, müsaitlik, olanaklar) ve
/// altında sapma, yön ve konum ipucu.
///
/// Kart düğme değildir: kaydırmak yalnızca seçer, değiştirme sayfanın "Bu istasyonu seç" düğmesiyle yapılır.
/// VoiceOver'da kart tek öğedir ve "Bu istasyonu seç" ayrı eylemdir.
struct StopAlternativeCard: View {
    /// Kartta gösterilen en çok olanak simgesi (durak kartıyla aynı).
    static let amenityLimit = PlanStopRow.amenityLimit

    let alternative: StopAlternative
    /// Kartın ve haritadaki işaretin numarası (1'den) ve alternatif sayısı.
    let number: Int
    let count: Int
    let onSelect: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            header
            summary
            details
        }
        .stopEditCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAction(named: Text("routePlanning.editStop.select", bundle: .onsarj), onSelect)
        .accessibilityIdentifier("routePlanning.editStop.alternative")
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                StopEditCardParts.label(
                    PlanTimelineText.format("routePlanning.editStop.alternativeNumber", locale: locale, number))
                Text(verbatim: alternative.station.network?.name ?? alternative.station.name)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                if alternative.station.network != nil {
                    Text(verbatim: alternative.station.name)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: PlanFormat.delta(minutes: alternative.tripDeltaMinutes, locale: locale))
                .font(Typography.numeric.weight(.semibold))
                .foregroundStyle(alternative.tripDeltaMinutes < 0 ? Theme.availabilityAvailable : Theme.textPrimary)
        }
    }

    private var summary: some View {
        StopEditCardParts.summary(
            powerKw: alternative.maxPowerKw, available: alternative.availableCount, total: alternative.totalCount,
            amenities: alternative.amenities, locale: locale)
    }

    /// Sapma, yön ve konum ipucu; dar ekranda ve büyük yazıda alt satıra kayar.
    private var details: some View {
        WrappingHStack(spacing: Spacing.md) {
            detail(.detour, StopEditText.detour(alternative.detourMinutes, locale: locale))
            if let side = StopEditText.side(alternative.roadSide, locale: locale) {
                detail(.roadSide, side)
            }
            if let position = StopEditText.position(alternative.positionHint, locale: locale) {
                Text(verbatim: position)
            }
        }
        .font(Typography.caption)
        .foregroundStyle(Theme.textSecondary)
    }

    private func detail(_ icon: AppIcon, _ text: String) -> some View {
        HStack(spacing: Spacing.xs) {
            icon
            Text(verbatim: text)
        }
    }

    /// "Alternatif 2 / 6, Trugo Alanya Okurcalar, yolculuğa 1 dk. ekler, yol yönünde, 2 dk. sapma, daha geç,
    /// 160 kW, 2 soketin 2 tanesi müsait, varışta %22".
    private var accessibilityText: String {
        PlanTimelineText.joined([
            PlanTimelineText.format("routePlanning.editStop.alternativePosition", locale: locale, number, count),
            alternative.station.name,
            StopEditText.tripEffect(alternative.tripDeltaMinutes, locale: locale),
            StopEditText.side(alternative.roadSide, locale: locale),
            StopEditText.detour(alternative.detourMinutes, locale: locale),
            StopEditText.position(alternative.positionHint, locale: locale),
            PlanTimelineText.power(alternative.maxPowerKw, locale: locale),
            StopEditText.ratioAccessibility(
                available: alternative.availableCount, total: alternative.totalCount, locale: locale),
            PlanTimelineText.format(
                "routePlanning.editStop.arrivalBattery", locale: locale,
                PlanFormat.percent(alternative.arrivalPercent, locale: locale)),
        ])
    }
}
