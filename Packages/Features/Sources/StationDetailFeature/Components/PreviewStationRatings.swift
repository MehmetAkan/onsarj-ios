#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme verisi: favoriler ve oylar. Değerler örnektir.
enum PreviewStationRatings {
    enum Content {
        case rated
        case empty
        case loading
        case failure
    }

    static let distribution = RatingDistribution(
        summary: RatingSummary(average: 4.6, count: 23), counts: [1: 0, 2: 1, 3: 1, 4: 6, 5: 15])

    static func sources(stations: any StationRepository, ratings: Content = .rated) -> StationDetailSources {
        StationDetailSources(
            stations: stations, favorites: PreviewFavoriteStations(), ratings: PreviewStationRating(content: ratings),
            authorizeRating: { true })
    }
}

struct PreviewFavoriteStations: FavoriteStations {
    func favorites() async throws -> [StationListItem] { [] }
    func setFavorite(_ id: Station.ID, _ isFavorite: Bool) async throws {}
}

struct PreviewStationRating: StationRating {
    let content: PreviewStationRatings.Content

    func rating(of id: Station.ID) async throws -> RatingDistribution? {
        switch content {
        case .rated: return PreviewStationRatings.distribution
        case .empty: return nil
        case .loading:
            try await Task.sleep(for: .seconds(3_600))
            return nil
        case .failure: throw URLError(.notConnectedToInternet)
        }
    }

    func rate(_ id: Station.ID, score: Int) async throws -> RatingDistribution? {
        PreviewStationRatings.distribution
    }

    func removeRating(of id: Station.ID) async throws {}
}
#endif
