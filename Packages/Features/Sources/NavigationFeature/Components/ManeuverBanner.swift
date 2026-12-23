import DesignSystem
import NavigationEngine
import SwiftUI

/// Üstteki manevra bandı: simge, manevraya kalan mesafe ve talimat.
///
/// Zemin bulanık, yarı saydam sistem malzemesidir (`.regularMaterial`) ve ince kenar çizgisi ile gölgeyle haritadan
/// ayrılır; malzeme her harita renginde metni okunur tutar ve "Saydamlığı Azalt" açıkken iOS onu kendiliğinden dolu
/// zemine çevirir. Gölge yalnızca kartın dışına düşer: yarı saydam zeminin içinden görünüp karttaki öğelere gölge
/// vermiş gibi durmaz. Yön oku yumuşak, kenarlıklı ve gölgesiz bir karonun içindedir.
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
                .font(Typography.title)
                .foregroundStyle(Theme.onInfoSubtle)
                .padding(Spacing.md)
                .background(Theme.infoSoft, in: tileShape)
                .overlay(tileShape.strokeBorder(Theme.infoSubtle))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(NavigationText.maneuverDistance(meters: maneuver.distanceMeters))
                    .font(Typography.numericLarge)
                Text(maneuver.text)
                    .font(Typography.headline)
                    .lineLimit(2)
            }
            .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 0)
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: shape)
        .overlay(shape.strokeBorder(Theme.borderSubtle))
        .background { outerShadow }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.maneuver")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }

    private var tileShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
    }

    /// Kartın gölgesi; kartın kapladığı alan maskeyle oyulur, böylece gölge yalnızca dışarıda görünür.
    private var outerShadow: some View {
        shape
            .fill(Theme.shadowFloating)
            .shadow(color: Theme.shadowFloating, radius: Spacing.md, y: Spacing.xs)
            .mask {
                Rectangle()
                    .padding(-Spacing.xxxl)
                    .overlay(shape.blendMode(.destinationOut))
                    .compositingGroup()
            }
            .accessibilityHidden(true)
    }
}
