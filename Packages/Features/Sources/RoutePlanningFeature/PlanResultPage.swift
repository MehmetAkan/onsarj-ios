import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan sonucu sayfası (`Docs/Design/rota-plan-referans.jpg`): üstte geri, hedefin adı ve plan seçenekleri;
/// yatay kaydırılan alternatif kartları ve sayfa göstergesi; en altta "Haritada gör" ve "Sürüş".
///
/// Kart kaydırılınca seçili alternatif değişir ve harita o rotayı koyu mavi çizer; haritada bir alternatife
/// dokunulunca kart o alternatife kayar (ikisi de `PlanResultModel.selectedID`).
///
/// **Kademeler:** orta kademe içerik yüksekliğindedir (özet kartları, sayfa noktaları, "Sürüş"); ideal yüksekliğini
/// `onIdealHeightChange` ile bildirir. Sayfa yukarı çekilince (`isExpanded`) özet kartlarının altında seçili
/// alternatifin durak listesi (`PlanTimelineView`) kayar; alt düğmeler iki kademede de altta sabittir, liste onların
/// arkasından kayar. Bir karta dokununca `onSelectStop`; şarj durağının ⋮ menüsünden "Haritada yakından incele"
/// `onInspectStop`, "Alternatif istasyon bul" `onFindAlternatives` çağrılır.
///
/// **Alt düğmeler:** solda içeriği kadar "Haritada gör" (`onShowMap`, planı haritada durak durak gezer), kalan
/// genişlikte "Sürüş"; vurgu Sürüş'tedir.
///
/// **Kaydet:** her kartın sağ üstündeki yer imi ad modalını (`PlanSaveSheet`) açar; kayıt `PlanSaveModel`'dedir.
///
/// **Bildirim:** durak düzenlendikten sonra sayfanın üstünde, geri okunun yanında değişikliğin özeti ve "Geri al"
/// yeşil bildirimle görünür (`StatusToast`); birkaç saniye sonra kendiliğinden kapanır, VoiceOver açıkken kullanıcı
/// kapatır. Seçili planda sorun anlatan bir uyarı varsa (`PlanWarningNotice`) turuncu uyarı bildirimiyle bir kez
/// görünür.
///
/// **Bekleme:** iskelet kartın altında hesabın adımları (`PlanStageProgress`).
///
/// **Hatalar:** ulaşılamıyor → plan seçenekleri, araç yok → araç ekle, karayolu yok → geri (hedefleri düzenle),
/// bağlantı yok / istek sınırı / diğer → tekrar dene.
struct PlanResultPage: View {
    let title: String
    @Bindable var model: PlanResultModel
    let saveModel: PlanSaveModel
    /// Kayıt adının önerisi ("Antalya → Gaziantep").
    let defaultSaveName: String
    /// Büyük kademede mi; durak listesi yalnızca o zaman çizilir.
    let isExpanded: Bool
    /// İstekteki başlangıç noktası; durak listesindeki başlangıç kartının adı.
    let origin: RoutePoint?
    let onBack: () -> Void
    let onPlanOptions: () -> Void
    let onAddVehicle: () -> Void
    let onStartDriving: (RoutePlan) -> Void
    let onSelectStop: (RoutePlanStop) -> Void
    let onShowMap: () -> Void
    let onInspectStop: (Int) -> Void
    let onFindAlternatives: (Int) -> Void
    let onIdealHeightChange: (CGFloat) -> Void
    @Environment(\.locale) private var locale
    /// Ad modalı açık olan alternatif.
    @State private var naming: RoutePlan?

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
        .statusToast(
            toast,
            placement: .modalHeader(leadingButton: true),
            action: changeAction,
            visibleDuration: model.change == nil ? StatusToast.defaultDuration : StatusToast.actionDuration,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: dismissToast
        )
        .onChange(of: model.selectedID) { model.noticeWarning() }
        .sheet(item: $naming) { plan in
            PlanSaveSheet(
                defaultName: defaultSaveName,
                onSave: { await saveModel.save(plan, name: $0) },
                onDone: { naming = nil }
            )
            .onsarjDynamicTypeRange()
        }
    }

    /// Durak düzenlemesinin bildirimi; yoksa planın uyarısı, o da yoksa kaydın bildirimi.
    private var toast: StatusToast? {
        if let change = model.change {
            return StatusToast(
                change.kind == .failed ? .error : .success, message: StopEditText.banner(change, locale: locale),
                id: change.id)
        }
        if let warning = model.warning {
            return StatusToast(
                .warning, message: warning.kind.message(locale), detail: warning.kind.detail(locale), id: warning.id)
        }
        return saveModel.toast
    }

    private func dismissToast() {
        if model.change != nil {
            model.dismissChange()
        } else if model.warning != nil {
            model.dismissWarning()
        } else {
            saveModel.toast = nil
        }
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
                        PlanTimelineView(
                            plan: plan, origin: origin, onSelect: onSelectStop, onInspectStop: onInspectStop,
                            onFindAlternatives: onFindAlternatives
                        )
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
        case .failed(.noRoute(let problem, let pointCount)):
            message(
                Text(verbatim: PlanNoRouteText.message(for: problem, pointCount: pointCount, locale: locale)),
                action: "routePlanning.editDestinations", perform: onBack)
        case .failed(.offline):
            message("routePlanning.error.offline", action: "common.retry", perform: model.retry)
        case .failed(.rateLimited):
            message("routePlanning.error.rateLimited", action: "common.retry", perform: model.retry)
        case .failed(.other):
            message("routePlanning.error.failed", action: "common.retry", perform: model.retry)
        }
    }

    /// "Haritada gör" ve "Sürüş"; plan yokken ikisi de devre dışı.
    private var drivingButton: some View {
        HStack(spacing: Spacing.sm) {
            SecondaryButton("routePlanning.planMap.show", icon: .planMap, bundle: .onsarj, fillsWidth: false) {
                onShowMap()
            }
            .accessibilityIdentifier("routePlanning.planMap.show")
            PrimaryButton("routePlanning.drive", icon: .directions, bundle: .onsarj) {
                if let plan = model.selectedPlan { onStartDriving(plan) }
            }
        }
        .disabled(model.selectedPlan == nil)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.md)
    }

    /// Son düzenlemenin bildirimindeki "Geri al"; yalnızca geri alınabiliyorsa. Düzenleme başarılıysa bildirim yeşil,
    /// plan alınamadıysa kırmızıdır.
    private var changeAction: StatusToastAction? {
        guard model.change?.canUndo == true else { return nil }
        return StatusToastAction(
            Text("routePlanning.editStop.undo", bundle: .onsarj),
            accessibilityIdentifier: "routePlanning.editStop.undo",
            perform: model.undo
        )
    }

    /// İskelet kart ve hesabın adımları. Haritada tahmini rota kalır.
    private var loading: some View {
        VStack(spacing: Spacing.md) {
            PlanSummaryCard(plan: PlanResultPlaceholder.plan)
                .redacted(reason: .placeholder)
                .accessibilityHidden(true)
            PlanStageProgress(stage: model.stage)
        }
        .padding(.horizontal, Spacing.screenMargin)
    }

    private func alternatives(_ plans: [RoutePlan]) -> some View {
        VStack(spacing: Spacing.md) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.sm) {
                    ForEach(plans) { plan in
                        PlanSummaryCard(
                            plan: plan,
                            save: .init(
                                isSaved: saveModel.isSaved(plan), isSaving: saveModel.savingID == plan.id,
                                action: { naming = plan })
                        )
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
        message(Text(key, bundle: .onsarj), action: action, perform: perform)
    }

    private func message(_ text: Text, action: LocalizedStringKey, perform: @escaping () -> Void) -> some View {
        VStack(spacing: Spacing.md) {
            text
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
