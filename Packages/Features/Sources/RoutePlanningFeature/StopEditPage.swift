import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Alternatif istasyonlar" sayfası (kodda "Durağı düzenle"): plan sonucunun yığınına itilir (durak kartındaki ⋮
/// menüsünden "Alternatif istasyon bul" veya "Haritada plan"daki aynı adlı düğme). Sayfa içerik yüksekliğindedir;
/// harita ekranın büyük kısmını kaplar ve dokunmaya açık kalır.
///
/// Yukarıdan aşağıya: başlık (geri açıldığı sayfaya, X plan sonucuna döner), yatay kayan süzgeç çipleri, yana
/// kaydırılan kart şeridi (ilk kart düzenlenen durak, ardından alternatifler; sonraki kartın kenarı görünür), sayfa
/// göstergesi ve seçili karta göre değişen düğme: alternatifte "Bu istasyonu seç" (`onReplace`), düzenlenen durakta
/// "Bu istasyondan kaçın" (onaydan sonra `onAvoid`). Kaydırmak yalnızca kartı seçer; harita seçili istasyona
/// yakınlaşır (ev sahibi, `StopEditModel.mapFocus`). Yalnızca düğmeler planı değiştirir.
struct StopEditPage: View {
    /// Sonraki kartın görünen kenarı için kartın şeritten dar kaldığı pay.
    private static let peek = Spacing.lg

    let model: StopEditModel
    let onReplace: (StopAlternative) -> Void
    let onAvoid: (_ permanently: Bool) -> Void
    let onBack: () -> Void
    let onClose: () -> Void
    let onIdealHeightChange: (CGFloat) -> Void
    @State private var isConfirmingAvoid = false
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            ModalHeader(
                Text("routePlanning.editStop.title", bundle: .onsarj),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )
            filters
                .padding(.top, Spacing.xs)
            cards
                .padding(.top, Spacing.md)
            PageIndicator(count: model.cards.count, currentIndex: model.selectedIndex)
                .padding(.top, Spacing.md)
            action
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.md)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { onIdealHeightChange($0) }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
        .task { await model.load() }
        .avoidStationConfirmation(isPresented: $isConfirmingAvoid, onAvoid: onAvoid)
    }

    // MARK: - Parçalar

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                ForEach(StopEditModel.Filter.allCases, id: \.self) { filter in
                    SelectableChip(
                        Text(StopEditText.title(of: filter), bundle: .onsarj), isSelected: model.isSelected(filter)
                    ) {
                        model.toggle(filter)
                    }
                    .accessibilityIdentifier(StopEditText.identifier(of: filter))
                }
            }
        }
        .contentMargins(.horizontal, Spacing.screenMargin, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    /// Kart şeridi. Kartlar aynı yükseklikte (en uzun kart); seçim modelle iki yönlü bağlı.
    private var cards: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(model.cards, id: \.self) { card in
                    cardView(card)
                        .containerRelativeFrame(.horizontal) { length, _ in length - Self.peek }
                        .id(card)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Spacing.screenMargin, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollPosition(
            id: Binding(get: { model.selectedCard }, set: { card in card.map(model.select) }), anchor: .leading)
    }

    @ViewBuilder
    private func cardView(_ card: StopEditModel.Card) -> some View {
        switch card {
        case .current:
            ChargeStopCard(
                stop: model.stop,
                label: PlanTimelineText.localized("routePlanning.editStop.currentStop", locale: locale)
            )
            .accessibilityAction(named: Text("routePlanning.editStop.avoid", bundle: .onsarj)) {
                isConfirmingAvoid = true
            }
            .accessibilityIdentifier("routePlanning.editStop.current")
        case .alternative(let id):
            if let alternative = model.visibleAlternatives.first(where: { $0.id == id }),
                let number = model.number(of: alternative)
            {
                StopAlternativeCard(
                    alternative: alternative, number: number, count: model.visibleAlternatives.count
                ) {
                    onReplace(alternative)
                }
            }
        case .message:
            if let message = model.message {
                StopEditMessageCard(
                    message: message, onRetry: { Task { await model.load() } }, onClearFilters: model.clearFilters)
            }
        }
    }

    /// Seçili karta göre düğme: alternatifte "Bu istasyonu seç", düzenlenen durakta "Bu istasyondan kaçın",
    /// açıklama kartında yok. İki düğmenin gizli kopyaları yeri tutar (`hidden` erişilebilirlikte de yoktur): kart
    /// değişince sayfa yüksekliği zıplamaz.
    private var action: some View {
        ZStack {
            selectButton(nil).hidden()
            avoidButton.hidden()
            if let alternative = model.selectedAlternative {
                selectButton(alternative)
            } else if model.selectedCard == .current {
                avoidButton
            }
        }
    }

    private func selectButton(_ alternative: StopAlternative?) -> some View {
        PrimaryButton("routePlanning.editStop.select", bundle: .onsarj) {
            if let alternative { onReplace(alternative) }
        }
        .accessibilityIdentifier("routePlanning.editStop.select")
    }

    private var avoidButton: some View {
        AvoidStationButton { isConfirmingAvoid = true }
    }
}

#if DEBUG
struct StopEditPagePreviews: PreviewProvider {
    static var previews: some View {
        PreviewMatrix { _ in
            NavigationStack {
                StopEditPage(
                    model: StopEditModel(stopIndex: 1, stop: PreviewTimelinePlan.plan.stops[1]) {
                        PreviewStopAlternatives.all
                    },
                    onReplace: { _ in }, onAvoid: { _ in }, onBack: {}, onClose: {}, onIdealHeightChange: { _ in })
            }
            .environment(\.timeZone, PreviewTimelinePlan.timeZone)
        }
    }
}
#endif
