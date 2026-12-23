import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// Kategori çipiyle açılan liste: başlıkta "Yakındaki restoranlar" ve X, altında yakından uzağa yerler. Bir yere
/// dokunmak `onSelect` ile bildirilir; yer kartını açmak uygulama katmanının işidir (CLAUDE.md 5.3 kural 1).
public struct CategoryPlacesView: View {
    @State private var model: CategoryPlacesModel
    private let onSelect: (RoutePoint) -> Void
    private let onClose: () -> Void

    /// - Parameters:
    ///   - model: Listenin durumu.
    ///   - onSelect: Bir yere dokunuldu; yerin adı, adresi ve koordinatıyla.
    ///   - onClose: X'e dokunuldu.
    public init(
        model: CategoryPlacesModel, onSelect: @escaping (RoutePoint) -> Void, onClose: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.onSelect = onSelect
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: Spacing.lg) {
            ModalHeader(
                Text(Self.titleKey(model.category), bundle: .onsarj),
                closeLabel: Text("common.close", bundle: .onsarj), onClose: onClose)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(Theme.backgroundSheet)
        .task { await model.load() }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            ProgressView()
                .padding(.top, Spacing.xl)
        case .empty:
            Text("placeCategory.empty", bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.top, Spacing.xl)
        case .failed(let isOffline):
            RetryMessage(
                Text(isOffline ? "placeCategory.offline" : "placeCategory.loadFailed", bundle: .onsarj),
                retryTitle: Text("common.retry", bundle: .onsarj),
                onRetry: { Task { await model.load() } }
            )
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.top, Spacing.xl)
        case .loaded(let places):
            list(places)
        }
    }

    private func list(_ places: [NearbyPlace]) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(places) { place in
                    Button {
                        onSelect(place.routePoint)
                    } label: {
                        NearbyPlaceRow(place: place)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("placeCategory.row")
                    if place.id != places.last?.id {
                        Divider().padding(.leading, Spacing.screenMargin)
                    }
                }
            }
            .padding(.bottom, Spacing.xl)
        }
        .refreshable { await model.load() }
    }

    static func titleKey(_ category: PlaceCategory) -> LocalizedStringKey {
        switch category {
        case .restaurant: "placeCategory.title.restaurant"
        case .cafe: "placeCategory.title.cafe"
        case .mosque: "placeCategory.title.mosque"
        case .market: "placeCategory.title.market"
        case .pharmacy: "placeCategory.title.pharmacy"
        case .atm: "placeCategory.title.atm"
        case .hotel: "placeCategory.title.hotel"
        }
    }
}

/// Listedeki bir yer: ad, altında adres, sağda uzaklık.
private struct NearbyPlaceRow: View {
    let place: NearbyPlace
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(place.name)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                if let address = place.address {
                    Text(address)
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let km = place.distanceKm {
                Text(TravelFormat.nearbyDistance(km: km, locale: locale))
                    .font(Typography.numericSmall)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityLabel(TravelFormat.nearbyDistance(km: km, width: .wide, locale: locale))
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.md)
        .frame(minHeight: Spacing.minTapTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
private struct PreviewCategorySource: PlaceCategorySearching {
    let places: [NearbyPlace]

    func places(in category: PlaceCategory, near center: GeoCoordinate) async throws -> [NearbyPlace] {
        places
    }
}

#Preview("Yakındaki restoranlar") {
    let center = GeoCoordinate(latitude: 36.8969, longitude: 30.7133)
    let places = [
        NearbyPlace(
            id: "1", name: "Örnek Lokanta", address: "Örnek Mahallesi", coordinate: center, distanceKm: 0.35),
        NearbyPlace(id: "2", name: "Örnek Kebapçı", address: nil, coordinate: center, distanceKm: 1.24),
    ]
    CategoryPlacesView(
        model: CategoryPlacesModel(
            category: .restaurant, center: center, source: PreviewCategorySource(places: places)),
        onSelect: { _ in }, onClose: {})
}
#endif
