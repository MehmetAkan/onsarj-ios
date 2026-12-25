import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfasının başındaki kayıtlı yerler: yan yana kayan sade kapsüller; solda bir ton koyu dairede simge,
/// sağında ad. Ev ve iş her zaman ilk ikisidir (kayıtlı değilse soluk "Ev ekle" / "İş ekle"), ardından diğer yerler.
/// Kayıtlı kapsüle basılı tutunca "Konumu değiştir" (ev, iş) ve "Sil" çıkar.
struct SearchSavedPlaceCapsules: View {
    let places: [SavedPlace]
    /// Kayıtlı yere dokunuldu.
    let onUse: (SavedPlace) -> Void
    /// Bu türde yer kaydedilecek ("Ev ekle", "İş ekle", "Konumu değiştir").
    let onSave: (SavedPlace.Kind) -> Void
    /// "Sil" seçildi.
    let onDelete: (SavedPlace) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                slot(.home, addKey: "search.setHome")
                slot(.work, addKey: "search.setWork")
                ForEach(places.filter { $0.kind == .other }) { place in
                    savedCapsule(place)
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
    }

    /// Ev ya da iş: kayıtlıysa kayıtlı kapsül, değilse "… ekle".
    @ViewBuilder
    private func slot(_ kind: SavedPlace.Kind, addKey: LocalizedStringKey) -> some View {
        if let place = places.first(where: { $0.kind == kind }) {
            savedCapsule(place)
        } else {
            SearchSavedPlaceCapsule(
                icon: SearchSavedPlaceText.icon(of: kind), title: Text(addKey, bundle: .onsarj), isPlaceholder: true
            ) {
                onSave(kind)
            }
        }
    }

    private func savedCapsule(_ place: SavedPlace) -> some View {
        SearchSavedPlaceCapsule(
            icon: SearchSavedPlaceText.icon(of: place.kind),
            title: Text(verbatim: SearchSavedPlaceText.name(of: place)),
            isPlaceholder: false
        ) {
            onUse(place)
        }
        .savedPlaceMenu(place, onChangeLocation: onSave, onDelete: onDelete)
    }
}

/// Tek kapsül: dairede simge ve tek satırlık ad. Uzun ad kısaltılır; kapsül en çok ekranın yarısı kadar genişler.
private struct SearchSavedPlaceCapsule: View {
    let icon: AppIcon
    let title: Text
    let isPlaceholder: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var maximumTitleWidth = Spacing.xxxl * 3

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                icon
                    .font(Typography.secondary)
                    .padding(Spacing.sm)
                    .background(Theme.backgroundCardStrong, in: Circle())
                title
                    .font(Typography.body)
                    .lineLimit(1)
                    .frame(maxWidth: maximumTitleWidth, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(isPlaceholder ? Theme.textSecondary : Theme.textPrimary)
            .padding(.leading, Spacing.xs)
            .padding(.trailing, Spacing.lg)
            .padding(.vertical, Spacing.xs)
            .frame(minHeight: Spacing.minTapTarget)
            .background(Theme.backgroundCard, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
