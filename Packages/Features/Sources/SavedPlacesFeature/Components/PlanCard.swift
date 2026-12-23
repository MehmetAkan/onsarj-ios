import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Kartta gösterilen plan: kayıtlı plan ya da son plan.
protocol PlanCardContent {
    var origin: SavedPlan.Point { get }
    var destination: SavedPlan.Point { get }
    var distanceKm: Double? { get }
    var totalDurationMinutes: Int? { get }
    var chargeStopCount: Int? { get }
    var createdAt: Date { get }
}

extension SavedPlan: PlanCardContent {}
extension RecentPlan: PlanCardContent {}

/// Planın kartı: başlık, güzergâh (başlangıç ve hedef, simgeleriyle), simgeli değerler (süre, mesafe, şarj durağı)
/// ve tarih. Karta dokunmak planı açar; sağ üstteki üç nokta seçenekleri açar. Kayıtlı planda başlık kaydın adı,
/// son planda hedefin adıdır.
struct PlanCard<Plan: PlanCardContent>: View {
    let plan: Plan
    let title: String
    /// Tarih satırının metin anahtarı (`%@` tarih).
    let dateKey: String
    /// Erişilebilirlik kimliklerinin öneki (`<önek>.card`, `<önek>.more`).
    let identifier: String
    let onOpen: () -> Void
    let onMore: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text(title)
                    .font(Typography.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.trailing, Spacing.xxl)
                route
                metrics
                Text(SavedText.date(of: plan, key: dateKey))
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
        .accessibilityIdentifier("\(identifier).card")
        .overlay(alignment: .topTrailing) {
            SavedMoreButton(action: onMore)
                .accessibilityIdentifier("\(identifier).more")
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
