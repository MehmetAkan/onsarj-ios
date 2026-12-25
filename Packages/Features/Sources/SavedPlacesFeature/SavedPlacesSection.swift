import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Kayıtlı yerler": yan yana kaydırılan kartlar. Ev ve iş her zaman ilk iki karttır (kayıtlı değilse "Ev ekle" ve
/// "İş ekle"), ardından diğer yerler eklenme sırasıyla. "Yer ekle" başlığın sağındaki düğmedir: kartların sonunda
/// durduğunda ev ve iş kayıtlıyken ekranın dışında kalıyor, yer eklenemiyormuş gibi görünüyordu.
///
/// Her kart genişliğin 4/11'idir: kenar boşluğuyla iki kart tam, üçüncünün yarısı kadarı görünür; kesik kart satırın
/// kaydığını belli eder.
struct SavedPlacesSection: View {
    let model: SavedPlacesModel
    let onOpen: (SavedPlace) -> Void
    let onAdd: (SavedPlace.Kind) -> Void
    let onMore: (SavedPlace) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            SavedSectionTitle(
                "saved.places.title",
                action: SavedSectionTitle.Action(
                    icon: .add, accessibilityLabel: Text("saved.places.add", bundle: .onsarj),
                    identifier: "savedPlaces.add", perform: { onAdd(.other) })
            )
            switch model.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: Spacing.xxxl)
            case .failed:
                RetryMessage(
                    Text("saved.places.loadFailed", bundle: .onsarj),
                    retryTitle: Text("common.retry", bundle: .onsarj),
                    onRetry: { Task { await model.load() } }
                )
                .padding(.horizontal, Spacing.screenMargin)
            case .loaded(let places):
                tiles(places)
            }
        }
    }

    private func tiles(_ places: [SavedPlace]) -> some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Spacing.md) {
                ForEach(Self.contents(of: places), id: \.id) { content in
                    tile(content)
                        .containerRelativeFrame(.horizontal, count: 11, span: 4, spacing: Spacing.md)
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .scrollIndicators(.hidden)
    }

    private func tile(_ content: SavedPlaceTile.Content) -> some View {
        switch content {
        case .place(let place):
            SavedPlaceTile(content: content, onTap: { onOpen(place) }, onMore: { onMore(place) })
        case .add(let kind):
            SavedPlaceTile(content: content, onTap: { onAdd(kind) }, onMore: {})
        }
    }

    /// Kart sırası: ev, iş, diğerleri.
    static func contents(of places: [SavedPlace]) -> [SavedPlaceTile.Content] {
        let fixed = [SavedPlace.Kind.home, .work].map { content(of: $0, in: places) }
        let others = places.filter { $0.kind == .other }.map(SavedPlaceTile.Content.place)
        return fixed + others
    }

    /// Ev ya da iş: kayıtlıysa kendisi, değilse ekleme kartı.
    private static func content(of kind: SavedPlace.Kind, in places: [SavedPlace]) -> SavedPlaceTile.Content {
        guard let place = places.first(where: { $0.kind == kind }) else { return .add(kind) }
        return .place(place)
    }
}

extension SavedPlaceTile.Content {
    var id: String {
        switch self {
        case .place(let place): "place-\(place.id.rawValue)"
        case .add(let kind): "add-\(kind)"
        }
    }
}
