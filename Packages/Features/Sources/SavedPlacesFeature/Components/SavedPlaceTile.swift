import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Kayıtlı yerler satırındaki kart: yuvarlak içinde simge, ad ve adres.
///
/// - **Kayıtlı yer:** dokunmak o yere rota oluşturur; sağ üstteki üç nokta seçenekleri açar.
/// - **Boş ev/iş ve "Yer ekle":** soluk çizilir; dokunmak kaydedilecek yerin seçimini başlatır.
struct SavedPlaceTile: View {
    enum Content {
        case place(SavedPlace)
        case add(SavedPlace.Kind)
    }

    let content: Content
    let onTap: () -> Void
    let onMore: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                icon
                Text(title)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(isPlaceholder ? Theme.textSecondary : Theme.textPrimary)
                    .lineLimit(1)
                Text(detail ?? " ")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .accessibilityHidden(detail == nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.md)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(isPlaceholder ? "saved.places.addHint" : "saved.places.openHint", bundle: .onsarj))
        .accessibilityIdentifier(identifier)
        .overlay(alignment: .topTrailing) {
            if case .place = content {
                SavedMoreButton(action: onMore)
                    .accessibilityIdentifier("\(identifier).more")
            }
        }
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private var icon: some View {
        (isPlaceholder && kind == .other ? AppIcon.add : SavedText.icon(of: kind))
            .font(Typography.body)
            .foregroundStyle(isPlaceholder ? Theme.textSecondary : Theme.textPrimary)
            .padding(Spacing.sm)
            .background(Theme.backgroundSheet, in: Circle())
    }

    private var isPlaceholder: Bool {
        if case .add = content { return true }
        return false
    }

    private var kind: SavedPlace.Kind {
        switch content {
        case .place(let place): place.kind
        case .add(let kind): kind
        }
    }

    private var title: String {
        switch content {
        case .place(let place): SavedText.name(of: place)
        case .add(.home): SavedText.localized("saved.places.addHome")
        case .add(.work): SavedText.localized("saved.places.addWork")
        case .add(.other): SavedText.localized("saved.places.add")
        }
    }

    private var detail: String? {
        if case .place(let place) = content { return SavedText.detail(of: place) }
        return nil
    }

    private var identifier: String {
        switch kind {
        case .home: "savedPlaces.home"
        case .work: "savedPlaces.work"
        case .other: isPlaceholder ? "savedPlaces.add" : "savedPlaces.place"
        }
    }
}
