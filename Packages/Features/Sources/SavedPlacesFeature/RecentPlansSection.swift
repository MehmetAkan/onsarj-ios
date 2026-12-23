import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Son planlar": kullanıcının başlattığı planlar, en yeni başta (en çok 20). Liste cihazda tutulmaz; ilk yükleme
/// başarısızsa (bağlantı yok) hata ve "Tekrar dene", liste boşsa kısa bir açıklama gösterilir.
struct RecentPlansSection: View {
    let model: RecentPlansModel
    let onOpen: (RecentPlan) -> Void
    let onMore: (RecentPlan) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            SavedSectionTitle("saved.recent.title")
            Group {
                switch model.state {
                case .loading:
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: Spacing.xxxl)
                case .failed:
                    RetryMessage(
                        Text("saved.recent.loadFailed", bundle: .onsarj),
                        retryTitle: Text("common.retry", bundle: .onsarj),
                        onRetry: { Task { await model.load() } }
                    )
                case .loaded(let plans) where plans.isEmpty:
                    Text("saved.recent.empty", bundle: .onsarj)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .loaded(let plans):
                    LazyVStack(spacing: Spacing.md) {
                        ForEach(plans) { plan in
                            PlanCard(
                                plan: plan, title: SavedText.destinationName(of: plan),
                                dateKey: "saved.recent.plannedOn", identifier: "recentPlans",
                                onOpen: { onOpen(plan) }, onMore: { onMore(plan) })
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
    }
}
