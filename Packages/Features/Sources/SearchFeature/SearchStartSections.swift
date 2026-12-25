import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Göz atma kipindeki aramanın (ana sayfa ve navigasyon) alan boşkenki liste satırları: kayıtlı yer kapsülleri;
/// "Kategoriler" başlığı ve 4×2 ızgara; "Son arananlar" başlığı ve geçmiş kabı (boşsa soluk bir satır).
///
/// Satırlar `SearchView`'un listesine doğrudan girer; kaydetme ve silme onayı `SearchView`'dadır.
struct SearchStartSections: View {
    let model: SearchModel
    let onCategory: (PlaceCategory) -> Void
    /// Bu türde yer kaydedilecek ("Ev ekle", "İş ekle", "Konumu değiştir").
    let onSave: (SavedPlace.Kind) -> Void
    /// Kayıtlı yerin silinmesi istendi.
    let onDelete: (SavedPlace) -> Void

    var body: some View {
        SearchSavedPlaceCapsules(places: model.savedPlaces, onUse: model.select, onSave: onSave, onDelete: onDelete)
            .fullWidthRow()
        section("search.categories") {
            SearchCategoryTiles { item in
                switch item {
                case .category(let category): onCategory(category)
                case .fuel: model.query = String(localized: "search.categoryTile.fuel", bundle: .onsarj)
                }
            }
        }
        section("search.recent") {
            Group {
                if model.history.isEmpty {
                    emptyHistory
                } else {
                    recentList
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .padding(.bottom, Spacing.xl)
    }

    /// Bölüm: başlık ve altındaki içerik tek liste satırında; başlıkla içerik arası her bölümde `Spacing.lg`.
    /// İçerik kendi kenar boşluğunu verir.
    private func section(_ key: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(key, bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Spacing.screenMargin)
            content()
        }
        .padding(.top, Spacing.xl)
        .fullWidthRow()
    }

    /// Son arananlar: kategori kartlarının zemininde, köşeleri yuvarlatılmış tek kap; satırlar arasında ince çizgi.
    /// Basılı tutunca "Sil" çıkar.
    private var recentList: some View {
        VStack(spacing: 0) {
            ForEach(Array(model.history.enumerated()), id: \.element.id) { index, item in
                if case .history(let entry) = item.target {
                    if index > 0 {
                        Rectangle()
                            .fill(Theme.borderSubtle)
                            .frame(height: 1)
                            .padding(.leading, Spacing.lg + Spacing.xxl + Spacing.md)
                    }
                    Button {
                        Task { await model.select(item) }
                    } label: {
                        SearchRecentRowView(
                            entry: entry, origin: model.distanceOrigin,
                            isResolving: model.resolvingRowID == item.id)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, Spacing.lg)
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await model.deleteHistory(item.id) }
                        } label: {
                            Label {
                                Text("common.delete", bundle: .onsarj)
                            } icon: {
                                AppIcon.delete.image
                            }
                        }
                    }
                }
            }
        }
        .padding(.vertical, Spacing.xs)
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.sheet))
    }

    // MARK: - Geçmiş

    private var emptyHistory: some View {
        Text("search.history.empty", bundle: .onsarj)
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
    }
}

extension View {
    /// Kenar boşluğunu içeriğin kendisi verdiği, ayırıcısız tam genişlik liste satırı.
    fileprivate func fullWidthRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
