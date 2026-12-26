import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Haritada dokunulan ara durağın kartı: üstte durağın bilgisi (ad, adres, "2. durak" ve rotadaki yeri), altında
/// "Rotadan çıkar" ve "Vazgeç". Yeni plan hesaplanırken eylemlerin yerinde bekleme görünür. Sunucu bataryayı tahmin
/// edemezse kart bataryayı sorar (ana sayfadaki çubukla); sürücü aynı düğmeyle isteği bu değerle yineler.
struct RouteStopCard: View {
    let preview: RouteStopPreview
    /// Durağın rotadaki yeri; rota yoksa `nil`.
    let routeInfo: PlaceRouteInfo?
    let onRemove: () -> Void
    /// Sorulan bataryayı çubuktan ayarla.
    let onSetBattery: (Int) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            details
            if preview.isPlanning {
                planning
            } else {
                if let percent = preview.batteryPercent {
                    Text("navigation.place.batteryQuestion", bundle: .onsarj)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    BatteryPicker(percent: percent, onSet: onSetBattery)
                }
                PrimaryButton("navigation.routeStop.remove", bundle: .onsarj, action: onRemove)
                    .accessibilityIdentifier("navigation.routeStop.remove")
                cancelButton
            }
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.routeStop")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(preview.point.displayName ?? "")
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
            if let subtitle = preview.point.subtitle {
                Text(subtitle)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            Text(position)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityIdentifier("navigation.routeStop.position")
        }
        .accessibilityElement(children: .combine)
    }

    /// "2. durak · 12 km ileride · Sağda"; rota yoksa yalnızca sıra.
    private var position: String {
        let number = NavigationText.format("navigation.routeStop.number", preview.number)
        guard let routeInfo else { return number }
        return "\(number) · \(PlaceCardText.route(routeInfo))"
    }

    private var planning: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(spacing: Spacing.md) {
                ProgressView()
                Text("navigation.place.planning", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("navigation.routeStop.planning")
            cancelButton
        }
    }

    private var cancelButton: some View {
        SecondaryButton("common.cancel", bundle: .onsarj, action: onCancel)
            .accessibilityIdentifier("navigation.routeStop.cancel")
    }
}

#if DEBUG
#Preview("Durak kartı") {
    let point = RoutePoint(
        kind: .place(
            name: "Bolu Dağı Tesisleri", subtitle: "Bolu Dağı, D-100",
            coordinate: GeoCoordinate(latitude: 40.75, longitude: 31.56)))
    VStack(spacing: Spacing.md) {
        RouteStopCard(
            preview: RouteStopPreview(
                stopIndex: 0, number: 1, point: point, coordinate: GeoCoordinate(latitude: 40.75, longitude: 31.56)),
            routeInfo: nil, onRemove: {}, onSetBattery: { _ in }, onCancel: {})
        RouteStopCard(
            preview: RouteStopPreview(
                stopIndex: 0, number: 2, point: point, coordinate: GeoCoordinate(latitude: 40.75, longitude: 31.56),
                batteryPercent: 42),
            routeInfo: nil, onRemove: {}, onSetBattery: { _ in }, onCancel: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundPrimary)
}
#endif
