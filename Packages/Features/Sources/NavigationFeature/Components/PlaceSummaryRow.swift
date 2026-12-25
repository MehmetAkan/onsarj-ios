import DesignSystem
import Localization
import OnsarjCore
import SwiftUI

/// Yer kartında puan ve açık/kapalı: "★ 4,3 · Şu an açık". Açıksa yazı yeşil, kapalıysa kırmızı noktayla başlar.
struct PlaceSummaryRow: View {
    let summary: PlaceSummary
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: Spacing.sm) {
            if let rating = summary.rating {
                HStack(spacing: Spacing.xs) {
                    AppIcon.rating
                        .foregroundStyle(Theme.batteryMedium)
                    Text(PlaceCardText.rating(rating, locale: locale))
                        .font(Typography.numericSmall)
                        .foregroundStyle(Theme.textPrimary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(ratingLabel(rating))
            }
            if let status = PlaceCardText.status(summary) {
                HStack(spacing: Spacing.xs) {
                    Circle()
                        .fill(isOpen ? Theme.availabilityAvailable : Theme.availabilityUnavailable)
                        .frame(width: Spacing.sm, height: Spacing.sm)
                        .accessibilityHidden(true)
                    Text(status)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .font(Typography.secondary)
        .accessibilityIdentifier("navigation.place.summary")
    }

    private var isOpen: Bool {
        summary.isAlwaysOpen || summary.isOpenNow == true
    }

    private func ratingLabel(_ rating: Double) -> String {
        NavigationText.format("placeDetail.rating.accessibility", PlaceCardText.rating(rating, locale: locale))
    }
}

/// Yer kartının metinleri.
enum PlaceCardText {
    /// "12 km ileride · Sağda", "850 m ileride", "Rotadan 1,2 km uzakta · 4,5 km ileride", "Geride kaldı".
    static func route(_ info: PlaceRouteInfo, locale: Locale = .current) -> String {
        if info.isBehind { return NavigationText.localized("navigation.place.behind") }
        let ahead = NavigationText.format(
            "navigation.place.ahead", TravelFormat.nearbyDistance(km: max(info.aheadMeters, 0) / 1_000, locale: locale))
        if !info.isOnRoute {
            let offRoute = NavigationText.format(
                "navigation.place.offRoute", TravelFormat.nearbyDistance(km: info.offsetMeters / 1_000, locale: locale))
            return "\(ahead) · \(offRoute)"
        }
        guard let side = info.shownSide else { return ahead }
        let sideText = NavigationText.localized(side == .left ? "navigation.place.left" : "navigation.place.right")
        return "\(ahead) · \(sideText)"
    }

    /// "4,3"
    static func rating(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// "Şu an açık", "Şu an kapalı", "24 saat açık"; bilinmiyorsa `nil`.
    static func status(_ summary: PlaceSummary) -> String? {
        if summary.isAlwaysOpen { return NavigationText.localized("placeDetail.hours.alwaysOpen") }
        guard let isOpen = summary.isOpenNow else { return nil }
        return NavigationText.localized(isOpen ? "placeDetail.hours.openNow" : "placeDetail.hours.closedNow")
    }
}
