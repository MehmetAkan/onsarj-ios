import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan sonucu sayfası (`Docs/Design/rota-plan-referans.jpg`): üstte geri, hedefin adı ve plan seçenekleri;
/// yatay kaydırılan alternatif kartları ve sayfa göstergesi; en altta "Sürüş".
///
/// Kart kaydırılınca seçili alternatif değişir ve harita o rotayı koyu mavi çizer; haritada bir alternatife
/// dokunulunca kart o alternatife kayar (ikisi de `PlanResultModel.selectedID`). Sayfa Hedefler gibi içerik
/// yüksekliğinde açılır, büyük kademeye çekilmez; ideal yüksekliğini `onIdealHeightChange` ile bildirir.
struct PlanResultPage: View {
    let title: String
    @Bindable var model: PlanResultModel
    let onBack: () -> Void
    let onPlanOptions: () -> Void
    let onAddVehicle: () -> Void
    let onStartDriving: (RoutePlan) -> Void
    let onIdealHeightChange: (CGFloat) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ModalHeader(
                Text(verbatim: title),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                trailingAction: .init(icon: .options, label: Text("plan.title", bundle: .onsarj), action: onPlanOptions)
            )
            content
                .padding(.top, Spacing.sm)
            if !model.isFailed {
                drivingButton
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { onIdealHeightChange($0) }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            loading
        case .loaded(let plans):
            alternatives(plans)
        case .failed(.unreachable):
            message("routePlanning.error.unreachable", action: "plan.title", perform: onPlanOptions)
        case .failed(.noVehicle):
            message("routePlanning.error.noVehicle", action: "routePlanning.addVehicle", perform: onAddVehicle)
        case .failed(.other):
            message("routePlanning.error.failed", action: "common.retry", perform: model.retry)
        }
    }

    private var drivingButton: some View {
        PrimaryButton("routePlanning.drive", icon: .directions, bundle: .onsarj) {
            if let plan = model.selectedPlan { onStartDriving(plan) }
        }
        .disabled(model.selectedPlan == nil)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.md)
    }

    /// İskelet kart ve "Rota planlanıyor…". Haritada tahmini rota kalır.
    private var loading: some View {
        VStack(spacing: Spacing.md) {
            PlanSummaryCard(plan: PlanResultPlaceholder.plan)
                .redacted(reason: .placeholder)
                .accessibilityHidden(true)
            HStack(spacing: Spacing.sm) {
                ProgressView()
                Text("routePlanning.planning", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, Spacing.screenMargin)
    }

    private func alternatives(_ plans: [RoutePlan]) -> some View {
        VStack(spacing: Spacing.md) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.sm) {
                    ForEach(plans) { plan in
                        PlanSummaryCard(plan: plan)
                            .containerRelativeFrame(.horizontal)
                            .id(plan.id)
                            .accessibilityElement(children: .contain)
                            .accessibilityIdentifier("routePlanning.planCard")
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, Spacing.screenMargin, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollPosition(id: $model.selectedID)
            if plans.count > 1 {
                PageIndicator(count: plans.count, currentIndex: model.selectedIndex)
            }
        }
    }

    /// Hata durumu: açıklama ve altında bir eylem.
    private func message(
        _ key: LocalizedStringKey, action: LocalizedStringKey, perform: @escaping () -> Void
    )
        -> some View
    {
        VStack(spacing: Spacing.md) {
            Text(key, bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            PrimaryButton(action, bundle: .onsarj, action: perform)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.lg)
    }
}

/// Yükleniyor halinde kart iskeletini çizen örnek plan. Gösterilmez: `.redacted(reason: .placeholder)` ile yalnızca
/// biçimi görünür; değerleri kullanıcıya ulaşmaz.
enum PlanResultPlaceholder {
    static let plan = RoutePlan(
        id: RoutePlan.ID("placeholder"), label: .recommended, totalDurationMinutes: 600, drivingMinutes: 500,
        chargingMinutes: 100, distanceKm: 800, energyKwh: 150, geometry: [], deltaMinutes: nil, advantage: nil,
        stops: [])
}
