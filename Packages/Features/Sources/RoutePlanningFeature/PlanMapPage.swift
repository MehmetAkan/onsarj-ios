import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Haritada plan" sayfası: plan sonucunun yığınına itilir (Sürüş'ün solundaki "Haritada gör", şarj durağının ⋮
/// menüsündeki "Haritada yakından incele" veya haritada şarj durağına uzun basma). Sayfa içerik yüksekliğindedir;
/// harita ekranın büyük kısmını kaplar ve dokunmaya açık kalır.
///
/// Yukarıdan aşağıya: başlık (geri ve X plan sonucuna döner), planın duraklarını gösteren yana kaydırılan kart
/// şeridi (sonraki kartın kenarı görünür) ve sayfa göstergesi. Şarj kartının sağ üst köşesinde iki simge düğme
/// (proje sahibinin kararı, 2026-12-12: alt alta iki geniş düğme yerine): "Alternatif istasyon bul"
/// (`onFindAlternatives`) ve "Bu istasyondan kaçın" (onaydan sonra `onAvoid`). VoiceOver'da ikisi ayrı düğmedir.
///
/// Kaydırmak yalnızca kartı seçer; harita seçili durağa sokak düzeyinde yakınlaşır (ev sahibi,
/// `PlanMapModel.mapFocus`).
struct PlanMapPage: View {
    /// Sonraki kartın görünen kenarı için kartın şeritten dar kaldığı pay ("Alternatif istasyonlar" ile aynı).
    private static let peek = Spacing.lg

    let model: PlanMapModel
    /// İstekteki başlangıç noktası; başlangıç kartının adı.
    let origin: RoutePoint?
    /// Seçili şarj durağının plandaki sırasıyla.
    let onFindAlternatives: (Int) -> Void
    let onAvoid: (_ stopIndex: Int, _ permanently: Bool) -> Void
    let onBack: () -> Void
    let onClose: () -> Void
    let onIdealHeightChange: (CGFloat) -> Void
    @State private var isConfirmingAvoid = false
    /// Şeritte görünen kart; açılışta boştur, ilk yerleşimden sonra seçili kart verilir.
    @State private var scrolledID: RoutePlanStop.ID?
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            ModalHeader(
                Text("routePlanning.planMap.title", bundle: .onsarj),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )
            cards
                .padding(.top, Spacing.xs)
            PageIndicator(count: model.stops.count, currentIndex: model.selectedIndex)
                .padding(.top, Spacing.md)
        }
        .padding(.bottom, Spacing.md)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { onIdealHeightChange($0) }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
        .avoidStationConfirmation(isPresented: $isConfirmingAvoid) { permanently in
            if let index = model.selectedChargeIndex { onAvoid(index, permanently) }
        }
    }

    // MARK: - Parçalar

    /// Kart şeridi. Kartlar aynı yükseklikte (en uzun kart). Şeridin konumu sayfanın kendi durumundadır
    /// (`scrolledID`) ve modelin seçimiyle iki yönlü eşlenir. Seçili kart, sayfa yığına itilme geçişini bitirip
    /// yerine oturunca (şeridin sol kenarı ekranın kenarında) verilir: geçiş sürerken verilen konum kayboluyor
    /// (iOS 27'de ölçüldü: `scrollPosition`'ın ilk değeri, `onAppear` ve `task` şeridi ilk kartta bırakıyordu).
    private var cards: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(Array(items.enumerated()), id: \.element.stop.id) { index, item in
                    card(item, index: index)
                        .containerRelativeFrame(.horizontal) { length, _ in length - Self.peek }
                        .id(item.stop.id)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Spacing.screenMargin, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $scrolledID, anchor: .leading)
        .onGeometryChange(
            for: Bool.self,
            of: { abs($0.frame(in: .global).minX) < 1 },
            action: { isInPlace in
                if isInPlace, scrolledID == nil { scrolledID = model.selectedStopID }
            }
        )
        .onChange(of: scrolledID) { _, id in
            if let id, id != model.selectedStopID { model.select(id) }
        }
        .onChange(of: model.selectedStopID) { _, id in
            guard id != scrolledID else { return }
            withAnimation(reduceMotion ? nil : .snappy) { scrolledID = id }
        }
    }

    /// Planın durakları, ara durak ve hedefin toplam süresiyle.
    private var items: [PlanTimeline.Stop] {
        PlanTimeline(plan: model.plan).rows
            .compactMap { row in
                if case .stop(let stop) = row { stop } else { nil }
            }
    }

    @ViewBuilder
    private func card(_ item: PlanTimeline.Stop, index: Int) -> some View {
        let position = PlanTimelineText.format(
            "routePlanning.planMap.position", locale: locale, index + 1, model.stops.count)
        if item.stop.isCharge {
            ChargeStopCard(
                stop: item.stop,
                label: PlanTimelineText.localized("routePlanning.timeline.kind.charge", locale: locale),
                headerTrailingInset: Self.actionsInset
            )
            .accessibilityValue(position)
            .accessibilityIdentifier("routePlanning.planMap.charge")
            .overlay(alignment: .topTrailing) {
                cardActions(item.stop, index: index)
            }
        } else {
            PlanPointCard(item: item, origin: origin)
                .accessibilityValue(position)
                .accessibilityIdentifier("routePlanning.planMap.point")
        }
    }

    /// İki simge düğmenin kartın başlığından aldığı yer: dokunma alanları kartın iç boşluğuna taşar.
    private static let actionsInset = 2 * Spacing.minTapTarget - Spacing.md

    /// Şarj kartının sağ üst köşesindeki simge düğmeler; kartın üstüne biner (VoiceOver'da kartın yanında ayrı öğeler).
    private func cardActions(_ stop: RoutePlanStop, index: Int) -> some View {
        HStack(spacing: 0) {
            CardIconButton(
                icon: .replaceStop, color: Theme.textPrimary,
                label: Text("routePlanning.stopMenu.alternatives", bundle: .onsarj)
            ) {
                onFindAlternatives(index)
            }
            .accessibilityIdentifier("routePlanning.planMap.alternatives")
            CardIconButton(
                icon: .avoidStation, color: Theme.textError,
                label: Text("routePlanning.editStop.avoid", bundle: .onsarj)
            ) {
                model.select(stop.id)
                isConfirmingAvoid = true
            }
            .accessibilityIdentifier("routePlanning.editStop.avoid")
        }
        .padding(Spacing.xs)
    }
}

#if DEBUG
struct PlanMapPagePreviews: PreviewProvider {
    static var previews: some View {
        PreviewMatrix { _ in
            NavigationStack {
                PlanMapPage(
                    model: PlanMapModel(plan: PreviewTimelinePlan.plan, startingAt: 1), origin: nil,
                    onFindAlternatives: { _ in }, onAvoid: { _, _ in }, onBack: {}, onClose: {},
                    onIdealHeightChange: { _ in })
            }
            .environment(\.timeZone, PreviewTimelinePlan.timeZone)
        }
    }
}
#endif
