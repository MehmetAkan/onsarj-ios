import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan sonucu sayfası (`Docs/Design/rota-plan-referans.jpg`): üstte geri, hedefin adı ve plan seçenekleri;
/// yatay kaydırılan alternatif kartları ve sayfa göstergesi; en altta "Sürüş".
///
/// Kart kaydırılınca seçili alternatif değişir ve harita o rotayı koyu mavi çizer; haritada bir alternatife
/// dokunulunca kart o alternatife kayar (ikisi de `PlanResultModel.selectedID`).
///
/// **Kademeler:** orta kademe içerik yüksekliğindedir (özet kartları, sayfa noktaları, "Sürüş"); ideal yüksekliğini
/// `onIdealHeightChange` ile bildirir. Sayfa yukarı çekilince (`isExpanded`) özet kartlarının altında seçili
/// alternatifin durak listesi (`PlanTimelineView`) kayar; "Sürüş" iki kademede de altta sabittir, liste onun
/// arkasından kayar. Bir karta dokununca `onSelectStop` çağrılır.
struct PlanResultPage: View {
    let title: String
    @Bindable var model: PlanResultModel
    /// Büyük kademede mi; durak listesi yalnızca o zaman çizilir.
    let isExpanded: Bool
    /// İstekteki başlangıç noktası; durak listesindeki başlangıç kartının adı.
    let origin: RoutePoint?
    let onBack: () -> Void
    let onPlanOptions: () -> Void
    let onAddVehicle: () -> Void
    let onStartDriving: (RoutePlan) -> Void
    let onSelectStop: (RoutePlanStop) -> Void
    let onIdealHeightChange: (CGFloat) -> Void

    var body: some View {
        Group {
            if isExpanded {
                expanded
            } else {
                compact
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
    }

    private var header: some View {
        ModalHeader(
            Text(verbatim: title),
            backLabel: Text("common.back", bundle: .onsarj),
            onBack: onBack,
            trailingAction: .init(icon: .options, label: Text("plan.title", bundle: .onsarj), action: onPlanOptions)
        )
    }

    /// Orta kademe: içerik yüksekliğinde.
    private var compact: some View {
        VStack(spacing: 0) {
            header
            content
                .padding(.top, Spacing.sm)
            if !model.isFailed {
                drivingButton
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { onIdealHeightChange($0) }
    }

    /// Büyük kademe: özet kartları ve durak listesi birlikte kayar, "Sürüş" altta sabit.
    private var expanded: some View {
        VStack(spacing: 0) {
            header
            ScrollView(.vertical) {
                VStack(spacing: Spacing.lg) {
                    content
                    if let plan = model.selectedPlan {
                        PlanTimelineView(plan: plan, origin: origin, onSelect: onSelectStop)
                            .padding(.horizontal, Spacing.screenMargin)
                    }
                }
                .padding(.top, Spacing.sm)
                .padding(.bottom, Spacing.lg)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !model.isFailed {
                    drivingButton
                }
            }
        }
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
