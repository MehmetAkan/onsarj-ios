import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Kayıtlı planın kartı: ad, güzergâh (başlangıç ve hedef, simgeleriyle), simgeli değerler (süre, mesafe, şarj
/// durağı) ve kayıt tarihi. Karta dokunmak planı açar; sağ üstteki üç nokta seçenekleri açar.
struct SavedPlanCard: View {
    let plan: SavedPlan
    let onOpen: () -> Void
    let onMore: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text(plan.name)
                    .font(Typography.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.trailing, Spacing.xxl)
                route
                metrics
                Text(SavedText.savedDate(plan))
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.lg)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("saved.plans.openHint", bundle: .onsarj))
        .accessibilityIdentifier("savedPlans.card")
        .overlay(alignment: .topTrailing) {
            SavedMoreButton(action: onMore)
                .accessibilityIdentifier("savedPlans.more")
        }
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private var route: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            point(plan.origin.name == nil ? .currentLocation : .routeStop, SavedText.originName(of: plan))
            point(.routeDestination, SavedText.destinationName(of: plan))
        }
    }

    private func point(_ icon: AppIcon, _ name: String) -> some View {
        Label {
            Text(name)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
        } icon: {
            icon.foregroundStyle(Theme.textSecondary)
        }
        .font(Typography.secondary)
    }

    @ViewBuilder private var metrics: some View {
        let metrics = SavedText.metrics(of: plan)
        if !metrics.isEmpty {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.lg) { metricLabels(metrics) }
                VStack(alignment: .leading, spacing: Spacing.xs) { metricLabels(metrics) }
            }
            .font(Typography.secondary.monospacedDigit())
            .foregroundStyle(Theme.textSecondary)
        }
    }

    private func metricLabels(_ metrics: [SavedText.Metric]) -> some View {
        ForEach(metrics, id: \.self) { metric in
            Label {
                Text(metric.text).lineLimit(1)
            } icon: {
                metric.icon
            }
        }
    }
}
