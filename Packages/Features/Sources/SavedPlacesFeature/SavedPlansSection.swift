import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Kayıtlı planlar": planların kartları, en yeni başta. Liste boşsa planın nasıl kaydedileceği anlatılır; ilk
/// yükleme başarısızsa hata ve "Tekrar dene".
struct SavedPlansSection: View {
    let model: SavedPlansModel
    let onOpen: (SavedPlan) -> Void
    let onMore: (SavedPlan) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            SavedSectionTitle("saved.plans.title")
            Group {
                switch model.state {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: Spacing.xxxl)
                case .failed:
                    RetryMessage(
                        Text("saved.plans.loadFailed", bundle: .onsarj),
                        retryTitle: Text("common.retry", bundle: .onsarj),
                        onRetry: { Task { await model.load() } }
                    )
                case .loaded(let plans) where plans.isEmpty:
                    emptyCard
                case .loaded(let plans):
                    LazyVStack(spacing: Spacing.md) {
                        ForEach(plans) { plan in
                            PlanCard(
                                plan: plan, title: plan.name, dateKey: "saved.plans.savedOn",
                                identifier: "savedPlans", onOpen: { onOpen(plan) }, onMore: { onMore(plan) })
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
    }

    private var emptyCard: some View {
        VStack(spacing: Spacing.sm) {
            AppIcon.saved
                .font(Typography.titleSmall)
                .foregroundStyle(Theme.textSecondary)
                .padding(Spacing.md)
                .background(Theme.backgroundSheet, in: Circle())
            Text("saved.plans.emptyTitle", bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("saved.plans.emptyMessage", bundle: .onsarj)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(Spacing.xl)
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .combine)
    }
}
