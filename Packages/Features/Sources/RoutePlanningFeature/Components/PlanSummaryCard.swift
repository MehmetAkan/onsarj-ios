import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan sonucundaki bir alternatifin özet kartı (`Docs/Design/rota-plan-referans.jpg`): büyük toplam süre ve etiket
/// rozeti; sürüş, şarj, mesafe, durak sayısı ve enerji; hedefe varış yüzdesi.
///
/// Değerler satıra sığmazsa alta kayar (`WrappingHStack`); büyük yazı boyutunda kart uzar, kesilmez. Değişen
/// sayılar sabit genişlikli rakamla yazılır (CLAUDE.md 6.6).
struct PlanSummaryCard: View {
    let plan: RoutePlan

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                let total = PlanFormat.duration(minutes: plan.totalDurationMinutes)
                Text(verbatim: total)
                    .font(Typography.numericLarge)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityLabel(Text("routePlanning.accessibility.total \(total)", bundle: .onsarj))
                Spacer(minLength: 0)
                if let label = plan.label {
                    PlanLabelBadge(label: label)
                }
            }
            WrappingHStack(spacing: Spacing.md) {
                let driving = PlanFormat.duration(minutes: plan.drivingMinutes)
                let charging = PlanFormat.duration(minutes: plan.chargingMinutes)
                let distance = PlanFormat.distance(km: plan.distanceKm)
                let stops = plan.chargeStopCount.formatted()
                let energy = PlanFormat.energy(kwh: plan.energyKwh)
                value(.planDriving, driving, Text("routePlanning.accessibility.driving \(driving)", bundle: .onsarj))
                value(
                    .planCharging, charging, Text("routePlanning.accessibility.charging \(charging)", bundle: .onsarj))
                value(
                    .planDistance, distance, Text("routePlanning.accessibility.distance \(distance)", bundle: .onsarj))
                value(
                    .planChargeStops, stops, Text("routePlanning.accessibility.chargeStops \(stops)", bundle: .onsarj))
                value(.planEnergy, energy, Text("routePlanning.accessibility.energy \(energy)", bundle: .onsarj))
            }
            if let percent = plan.destination?.arrivalBatteryPercent {
                arrival(percent)
            }
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
        .overlay { RoundedRectangle(cornerRadius: Radius.card).strokeBorder(Theme.borderSubtle) }
    }

    private func value(_ icon: AppIcon, _ text: String, _ accessibilityLabel: Text) -> some View {
        HStack(spacing: Spacing.xs) {
            icon.foregroundStyle(Theme.textSecondary)
            Text(verbatim: text)
                .foregroundStyle(Theme.textPrimary)
        }
        .font(Typography.numeric)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private func arrival(_ percent: Int) -> some View {
        HStack(spacing: Spacing.xs) {
            AppIcon.routeDestination
                .foregroundStyle(Theme.textSecondary)
            Text("routePlanning.arrival", bundle: .onsarj)
                .foregroundStyle(Theme.textSecondary)
            Text(verbatim: PlanFormat.percent(percent))
                .font(Typography.numeric.weight(.semibold))
                .foregroundStyle(Self.batteryColor(percent))
        }
        .font(Typography.secondary)
        .accessibilityElement(children: .combine)
    }

    /// Varış yüzdesinin rengi ana sayfadaki batarya çubuğuyla aynı eşiklerden gelir (`BatteryLevel.band`).
    static func batteryColor(_ percent: Int) -> Color {
        switch BatteryLevel(percent: percent).band {
        case .low: Theme.batteryLow
        case .medium: Theme.batteryMedium
        case .high: Theme.batteryHigh
        }
    }
}

/// Planın etiketi ("Önerilen", "En hızlı", "En az durak"): açık mavi zeminde koyu mavi metin.
struct PlanLabelBadge: View {
    let label: RoutePlanLabel

    var body: some View {
        Text(label.titleKey, bundle: .onsarj)
            .font(Typography.captionSmall.weight(.semibold))
            .foregroundStyle(Theme.onInfoSubtle)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(Theme.infoSubtle, in: Capsule())
    }
}

extension RoutePlanLabel {
    var titleKey: LocalizedStringKey {
        switch self {
        case .recommended: "routePlanning.label.recommended"
        case .fastest: "routePlanning.label.fastest"
        case .fewestStops: "routePlanning.label.fewestStops"
        }
    }
}
