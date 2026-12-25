import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Haritada gösterilen aramanın etiketi: yer türünün simgesi ve adı, aramanın durumu ve kaldıran "×".
///
/// Durum etiketin içinde yazar, böylece harita boş kalsa da sürücü nedenini görür: aranırken bekleme göstergesi,
/// rotanın önünde yer yoksa "Rotanın önünde bulunamadı", yalnızca rotanın dışında sonuç varsa "Rotada yok,
/// yakındakiler", bağlantı yoksa ya da arama yapılamadıysa mesaj ve "Tekrar dene". Satır sığmazsa (büyük yazı) durum
/// alt satıra geçer.
struct RouteSearchChip: View {
    let category: PlaceCategory
    let phase: RoutePlaceSearch.Phase
    let onRetry: () -> Void
    let onClear: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) { content }
                VStack(alignment: .leading, spacing: Spacing.xs) { content }
            }
            .accessibilityElement(children: .combine)
            if case .failed = phase {
                Button(action: onRetry) {
                    Text("common.retry", bundle: .onsarj)
                        .font(Typography.buttonSmall)
                        .foregroundStyle(Theme.textPrimary)
                        .frame(minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("navigation.search.retry")
            }
            CircleIconButton(
                icon: .close, accessibilityLabel: Text("navigation.search.clear", bundle: .onsarj), size: .compact,
                action: onClear
            )
            .accessibilityIdentifier("navigation.search.clear")
        }
        .padding(.leading, Spacing.md)
        .padding(.trailing, Spacing.xs)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
        .shadow(color: Theme.shadowFloating, radius: Spacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.search")
    }

    @ViewBuilder private var content: some View {
        Label {
            Text(category.titleKey, bundle: .onsarj)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
        } icon: {
            category.icon
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.mapSearchResultFill)
        }
        .lineLimit(1)
        status
    }

    @ViewBuilder private var status: some View {
        switch phase {
        case .idle, .loaded(hasOnRoute: true):
            EmptyView()
        case .loading:
            ProgressView()
                .accessibilityLabel(Text("navigation.search.loading", bundle: .onsarj))
        case .loaded(hasOnRoute: false):
            statusText("navigation.search.nearbyOnly")
        case .empty:
            statusText("navigation.search.empty")
        case .failed(let isOffline):
            statusText(isOffline ? "navigation.search.offline" : "navigation.search.failed")
        }
    }

    private func statusText(_ key: LocalizedStringKey) -> some View {
        Text(key, bundle: .onsarj)
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("navigation.search.status")
    }
}

#if DEBUG
#Preview("Haritadaki arama etiketi") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        RouteSearchChip(category: .pharmacy, phase: .loading, onRetry: {}, onClear: {})
        RouteSearchChip(category: .pharmacy, phase: .loaded(hasOnRoute: true), onRetry: {}, onClear: {})
        RouteSearchChip(category: .cafe, phase: .loaded(hasOnRoute: false), onRetry: {}, onClear: {})
        RouteSearchChip(category: .atm, phase: .empty, onRetry: {}, onClear: {})
        RouteSearchChip(category: .restaurant, phase: .failed(isOffline: true), onRetry: {}, onClear: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSubtle)
}
#endif
