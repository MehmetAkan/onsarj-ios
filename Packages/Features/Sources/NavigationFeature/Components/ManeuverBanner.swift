import DesignSystem
import NavigationEngine
import SwiftUI

/// Üstteki manevra bandı: simge, manevraya kalan mesafe ve talimat. Koyu zemin, sürüşte tek bakışta okunur.
struct ManeuverBanner: View {
    let maneuver: NavigationManeuver

    private static let icons: [NavigationManeuver.Kind: AppIcon] = [
        .straight: .maneuverStraight, .slightLeft: .maneuverSlightLeft, .left: .maneuverLeft,
        .sharpLeft: .maneuverLeft, .slightRight: .maneuverSlightRight, .right: .maneuverRight,
        .sharpRight: .maneuverRight, .uTurn: .maneuverUTurn, .roundabout: .maneuverRoundabout,
        .merge: .maneuverMerge, .exitLeft: .maneuverSlightLeft, .exitRight: .maneuverSlightRight,
        .arrive: .routeDestination,
    ]

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.lg) {
            (Self.icons[maneuver.kind] ?? .maneuverStraight)
                .font(Typography.display)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(NavigationText.maneuverDistance(meters: maneuver.distanceMeters))
                    .font(Typography.numericLarge)
                Text(maneuver.text)
                    .font(Typography.headline)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.onActionPrimary)
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity)
        .background(Theme.actionPrimary, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.maneuver")
    }
}
