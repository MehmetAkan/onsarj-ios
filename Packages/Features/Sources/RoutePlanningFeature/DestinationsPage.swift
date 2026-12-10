import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Hedefler sayfası (`Docs/Design/rota-hedefler-referans-2.jpg`): üstte geri, "Hedefler" ve plan seçenekleri;
/// nokta listesi; "Durak ekle" ve "Planı ters çevir"; en altta "Plan".
///
/// Sayfa içerik yüksekliğinde açılır: ideal yüksekliği (başlık + liste + "Plan") `onIdealHeightChange` ile bildirir.
/// Alt güvenli alan eklenmez: sistem `.height` kademesi onu kendisi ekler (iOS 18.5 ve 26.3'te ölçüldü). Liste uzarsa
/// (çok durak, büyük yazı) liste kayar, düğmeler altta kalır.
struct DestinationsPage: View {
    @Binding var draft: RouteDraft
    let model: DestinationsModel
    let onBack: () -> Void
    let onPlanOptions: () -> Void
    let onPick: (RoutePickTarget) -> Void
    let onPlan: (RouteDraft) -> Void
    let onIdealHeightChange: (CGFloat) -> Void

    @State private var headerHeight: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var footerHeight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            header
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { headerHeight = $0 }
            ScrollView {
                content
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            PrimaryButton("routePlanning.plan", icon: .directions, bundle: .onsarj) { onPlan(draft) }
                .disabled(!model.canPlan)
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.md)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { footerHeight = $0 }
        }
        .onChange(of: headerHeight + contentHeight + footerHeight, initial: true) { _, height in
            onIdealHeightChange(height)
        }
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
    }

    private var header: some View {
        ModalHeader(
            Text("routePlanning.title", bundle: .onsarj),
            backLabel: Text("common.back", bundle: .onsarj),
            onBack: onBack,
            trailingAction: .init(icon: .options, label: Text("plan.title", bundle: .onsarj), action: onPlanOptions)
        )
    }

    private var content: some View {
        VStack(spacing: Spacing.xs) {
            if let summary = model.estimateSummary {
                Text(verbatim: summary)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("routePlanning.estimateSummary")
            }
            RoutePointList(
                points: draft.points,
                isLocationAvailable: model.currentLocation != nil,
                showsRemove: model.showsRemoveButtons,
                onTap: { onPick(.replace($0)) },
                onRemove: { id in edit { $0.remove(id) } },
                onMove: { from, to in
                    edit { $0.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to) }
                }
            )
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) { actions }
                VStack(alignment: .leading, spacing: 0) { actions }
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.sm)
    }

    @ViewBuilder private var actions: some View {
        textButton("routePlanning.addStop", icon: .add) { onPick(.insertStop) }
        Spacer(minLength: 0)
        textButton("routePlanning.reverse", icon: .reverseRoute) { edit { $0 = $0.reversed() } }
    }

    /// "+ Durak ekle" ve "↕ Planı ters çevir": birincil renkte metin düğmesi, dokunma alanı en az 44 pt.
    private func textButton(_ titleKey: LocalizedStringKey, icon: AppIcon, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label {
                Text(titleKey, bundle: .onsarj)
            } icon: {
                icon
            }
            .font(Typography.buttonSmall)
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, Spacing.sm)
            .frame(minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func edit(_ change: (inout RouteDraft) -> Void) {
        withAnimation(reduceMotion ? nil : .snappy) {
            change(&draft)
        }
    }
}
