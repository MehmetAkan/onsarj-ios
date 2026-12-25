import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Kayıtlı yerler satırı: ev ve iş çipi, varsa diğer kayıtlı yerlerin çipleri ve en sonda dolgusuz "Kayıtlı ekle".
///
/// Ev ya da iş kayıtlıysa çip türün adını gösterir ("Ev", "İş") ve dokunuş o yeri doğrudan kullanır; kayıtlı değilse
/// "Ev ekle" / "İş ekle" olur ve dokunuş kaydetme aramasını açar. Diğer kayıtlı yerler adlarıyla görünür. Kayıtlı bir
/// çipe basılı tutunca "Konumu değiştir" (ev, iş) ve "Sil" çıkar. Dar ekranda veya büyük yazıda yatay kayar; taşmaz.
struct SavedPlacesChips: View {
    let places: [SavedPlace]
    /// Kayıtlı yere dokunuldu.
    let onUse: (SavedPlace) -> Void
    /// Bu türde yer kaydedilecek ("Ev ekle", "İş ekle", "Kayıtlı ekle", "Konumu değiştir").
    let onSave: (SavedPlace.Kind) -> Void
    /// "Sil" seçildi.
    let onDelete: (SavedPlace) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                slot(.home, addKey: "search.setHome")
                slot(.work, addKey: "search.setWork")
                ForEach(places.filter { $0.kind == .other }) { place in
                    savedChip(place)
                }
                addSavedButton
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
    }

    /// Ev ya da iş: kayıtlıysa kayıtlı çip, değilse "… ekle".
    @ViewBuilder
    private func slot(_ kind: SavedPlace.Kind, addKey: LocalizedStringKey) -> some View {
        if let place = places.first(where: { $0.kind == kind }) {
            savedChip(place)
        } else {
            CategoryChip(addKey, icon: SearchSavedPlaceText.icon(of: kind), bundle: .onsarj) { onSave(kind) }
        }
    }

    private func savedChip(_ place: SavedPlace) -> some View {
        CategoryChip(
            Text(verbatim: SearchSavedPlaceText.name(of: place)), icon: SearchSavedPlaceText.icon(of: place.kind)
        ) {
            onUse(place)
        }
        .savedPlaceMenu(place, onChangeLocation: onSave, onDelete: onDelete)
    }

    private var addSavedButton: some View {
        Button {
            onSave(.other)
        } label: {
            HStack(spacing: Spacing.xs) {
                AppIcon.add
                Text("search.addSaved", bundle: .onsarj)
                    .lineLimit(1)
            }
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, Spacing.sm)
            .frame(minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Kayıtlı yerin aramadaki adı ve simgesi; "Kaydedilenler" ekranıyla aynı: ev ve işte türün adı, diğerlerinde kayıt
/// adı.
enum SearchSavedPlaceText {
    static func name(of place: SavedPlace) -> String {
        switch place.kind {
        case .home: String(localized: "saved.places.home", bundle: .onsarj)
        case .work: String(localized: "saved.places.work", bundle: .onsarj)
        case .other: place.name
        }
    }

    static func icon(of kind: SavedPlace.Kind) -> AppIcon {
        switch kind {
        case .home: .home
        case .work: .work
        case .other: .place
        }
    }
}

extension View {
    /// Kayıtlı yerin basılı tutunca çıkan menüsü: "Konumu değiştir" (ev, iş) ve "Sil". Arama sayfasındaki çipler ve
    /// navigasyondaki aramanın ızgarası aynı menüyü kullanır.
    func savedPlaceMenu(
        _ place: SavedPlace,
        onChangeLocation: @escaping (SavedPlace.Kind) -> Void,
        onDelete: @escaping (SavedPlace) -> Void
    ) -> some View {
        contextMenu {
            if place.kind != .other {
                Button {
                    onChangeLocation(place.kind)
                } label: {
                    Label {
                        Text("saved.menu.changeLocation", bundle: .onsarj)
                    } icon: {
                        AppIcon.changeLocation
                    }
                }
            }
            Button(role: .destructive) {
                onDelete(place)
            } label: {
                Label {
                    Text("common.delete", bundle: .onsarj)
                } icon: {
                    AppIcon.delete
                }
            }
        }
    }
}
