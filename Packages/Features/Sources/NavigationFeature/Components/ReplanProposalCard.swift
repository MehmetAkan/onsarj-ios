import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// Sapma sonrası önerilen plan: yeni varış saati (mevcut tahmine göre farkıyla) ve şarj durağı sayısı; "Uygula" ve
/// "Şimdiki planla devam".
struct ReplanProposalCard: View {
    let plan: RoutePlan
    /// Mevcut planla tahmini varış; bilinmiyorsa fark gösterilmez.
    let currentArrival: Date?
    let onApply: () -> Void
    let onKeep: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("navigation.replan.proposal.title", bundle: .onsarj)
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
            Text(detail)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
            PrimaryButton("navigation.replan.apply", bundle: .onsarj, action: onApply)
                .accessibilityIdentifier("navigation.replan.apply")
            SecondaryButton("navigation.replan.keep", bundle: .onsarj, action: onKeep)
                .accessibilityIdentifier("navigation.replan.keep")
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        // Kapsayıcı öğe: kimliği düğmelerin kimliklerini ezmez.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.replan.proposal")
    }

    private var detail: String {
        let stops = NavigationText.format("navigation.replan.proposal.stops", plan.chargeStopCount)
        guard let arrival = plan.destination?.arrivalTime else { return stops }
        let clock = NavigationText.clock(arrival)
        guard let currentArrival else {
            return NavigationText.format("navigation.replan.proposal.arrival", clock, stops)
        }
        let delta = Self.deltaMinutes(from: currentArrival, to: arrival)
        return NavigationText.format(
            "navigation.replan.proposal.arrivalDelta", clock, Self.signedDuration(minutes: delta), stops)
    }

    static func deltaMinutes(from current: Date, to proposed: Date) -> Int {
        Int((proposed.timeIntervalSince(current) / 60).rounded())
    }

    /// İşaretli süre ("+12 dk", "−5 dk").
    static func signedDuration(minutes: Int) -> String {
        let magnitude = TravelFormat.duration(minutes: abs(minutes))
        return NavigationText.format(
            minutes < 0 ? "navigation.replan.delta.earlier" : "navigation.replan.delta.later", magnitude)
    }
}
