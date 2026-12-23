#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import StationService

/// Favoriler ve oylar: gerçek istemciler fixture backend'e (`FixtureTransport`) bağlı.
@Suite("Favori istasyonlar ve oylar")
struct StationUserDataTests {
    private let stations: RemoteStationRepository
    private let favorites: RemoteFavoriteStations
    private let ratings: RemoteStationRating

    /// Topluluk oyu olmayan istasyon.
    private static let lara = Station.ID("st_001")
    /// Topluluk oyu olan istasyon (4,6 · 23 oy).
    private static let second = Station.ID("st_002")

    init() {
        let backend = FixtureStationBackend(scenario: .default) { _ in nil }
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        stations = RemoteStationRepository(fixtureClient: client)
        favorites = RemoteFavoriteStations(fixtureClient: client)
        ratings = RemoteStationRating(client: client)
    }

    @Test("Favoriler en yeni başta; tekrar eklemek sırayı değiştirmez; detay favori bilgisini taşır")
    func favoriteList() async throws {
        #expect(try await favorites.favorites().isEmpty)
        try await favorites.setFavorite(Self.lara, true)
        try await favorites.setFavorite(Self.second, true)
        try await favorites.setFavorite(Self.lara, true)
        #expect(try await favorites.favorites().map(\.station.id) == [Self.second, Self.lara])
        #expect(try await stations.stationDetail(Self.lara).isFavorite)

        try await favorites.setFavorite(Self.lara, false)
        try await favorites.setFavorite(Self.lara, false)
        #expect(try await favorites.favorites().map(\.station.id) == [Self.second])
        #expect(try await stations.stationDetail(Self.lara).isFavorite == false)
    }

    @Test("Bilinmeyen istasyon: stationNotFound")
    func unknownStation() async {
        let unknown = Station.ID("st_yok")
        await #expect(throws: StationRepositoryError.stationNotFound) {
            try await favorites.setFavorite(unknown, true)
        }
        await #expect(throws: StationRepositoryError.stationNotFound) {
            try await ratings.rating(of: unknown)
        }
    }

    @Test("Oy vermek dağılıma bir oy ekler; değiştirmek taşır; silmek geri alır")
    func rateAndRemove() async throws {
        let base = try #require(try await ratings.rating(of: Self.second))

        let rated = try #require(try await ratings.rate(Self.second, score: 1))
        #expect(rated.summary.count == base.summary.count + 1)
        #expect(rated.count(of: 1) == base.count(of: 1) + 1)
        #expect(try await stations.stationDetail(Self.second).myRating == 1)

        let changed = try #require(try await ratings.rate(Self.second, score: 5))
        #expect(changed.summary.count == base.summary.count + 1)
        #expect(changed.count(of: 1) == base.count(of: 1))
        #expect(changed.count(of: 5) == base.count(of: 5) + 1)

        try await ratings.removeRating(of: Self.second)
        #expect(try await ratings.rating(of: Self.second) == base)
        #expect(try await stations.stationDetail(Self.second).myRating == nil)
    }

    @Test("Oyu olmayan istasyon: özet yok; ilk oy özeti başlatır")
    func firstVote() async throws {
        #expect(try await ratings.rating(of: Self.lara) == nil)
        let rated = try #require(try await ratings.rate(Self.lara, score: 4))
        #expect(rated.summary == RatingSummary(average: 4, count: 1))
        #expect(rated.counts == [1: 0, 2: 0, 3: 0, 4: 1, 5: 0])
    }

    @Test("1–5 dışındaki puan gönderilmez")
    func invalidScore() async throws {
        #expect(try await ratings.rate(Self.second, score: 0) == nil)
        #expect(try await ratings.rate(Self.second, score: 6) == nil)
        #expect(try await stations.stationDetail(Self.second).myRating == nil)
    }

    @Test("Dağılım eşlemesi: geçersiz anahtar atılır, eksik puan 0, oysuz özet nil")
    func distributionMapping() throws {
        let dto = RatingSummaryDTO(average: 4.5, count: 4, distribution: ["4": 2, "5": 2, "7": 9, "x": 1])
        let distribution = try #require(RatingDistributionMapper.distribution(from: dto))
        #expect(distribution.counts == [1: 0, 2: 0, 3: 0, 4: 2, 5: 2])
        #expect(distribution.summary == RatingSummary(average: 4.5, count: 4))
        #expect(RatingDistributionMapper.distribution(from: RatingSummaryDTO(average: 0, count: 0)) == nil)
        #expect(RatingDistributionMapper.distribution(from: nil) == nil)
    }
}
#endif
