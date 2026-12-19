import Foundation
import OnsarjDomain
import Testing

@testable import StationDetailFeature

@MainActor
@Suite("Favori düğmesi ve oylar sayfası")
struct StationRatingsModelTests {
    private let station = Station(
        id: Station.ID("st_002"), name: "Kaleiçi", network: nil,
        coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70), availability: .available)
    private let community = RatingDistribution(
        summary: RatingSummary(average: 4.6, count: 23), counts: [4: 9, 5: 14])

    private func detail(isFavorite: Bool) -> StationDetail {
        StationDetail(
            station: station, address: nil, city: nil, access: .public, operatorName: nil, greenEnergy: nil,
            maxPowerKw: nil, units: [], rating: community.summary, myRating: nil, isFavorite: isFavorite,
            attribution: nil, lastVerifiedAt: nil)
    }

    @Test("Favori iyimser değişir ve istek gider")
    func favoriteSucceeds() async throws {
        let favorites = RecordingFavorites()
        let stations = ScriptedStationRepository(results: [.success(detail(isFavorite: false))])
        let model = StationDetailModel(station: station, sources: .testing(stations: stations, favorites: favorites))
        await model.load()
        try await model.toggleFavorite()
        #expect(model.isFavorite)
        #expect(await favorites.requests == [true])
    }

    @Test("Favori isteği başarısızsa eski haline döner ve hata fırlatır")
    func favoriteFailureReverts() async {
        let favorites = RecordingFavorites(fails: true)
        let stations = ScriptedStationRepository(results: [.success(detail(isFavorite: true))])
        let model = StationDetailModel(station: station, sources: .testing(stations: stations, favorites: favorites))
        await model.load()
        await #expect(throws: URLError.self) { try await model.toggleFavorite() }
        #expect(model.isFavorite)
        #expect(await favorites.requests == [false])
    }

    @Test("Oy kaydedilir; detaydaki özet ve oy güncellenir; aynı oya dokunmak istek atmaz")
    func rateUpdatesDetail() async throws {
        let ratings = ScriptedRatings(summaries: [community])
        let stations = ScriptedStationRepository(results: [.success(detail(isFavorite: false))])
        let detailModel = StationDetailModel(
            station: station, sources: .testing(stations: stations, ratings: ratings))
        await detailModel.load()
        let model = StationRatingsModel(
            stationID: station.id, myRating: nil, sources: detailModel.sources, changes: detailModel.ratingChanges)
        await model.load()
        #expect(model.state == .loaded(community))

        #expect(try await model.rate(5) == .saved)
        #expect(model.myRating == 5)
        #expect(detailModel.myRating == 5)
        #expect(detailModel.rating == RatingSummary(average: 5, count: 1))
        #expect(try await model.rate(5) == nil)
        #expect(await ratings.scores == [5])
    }

    @Test("Misafir kayıt modalından vazgeçerse oy gönderilmez")
    func cancelledAuthorization() async throws {
        let ratings = ScriptedRatings(summaries: [community])
        let sources = StationDetailSources.testing(
            stations: ScriptedStationRepository(results: []), ratings: ratings, authorizeRating: { false })
        let model = StationRatingsModel(
            stationID: station.id, myRating: nil, sources: sources,
            changes: RatingChanges(summary: { _ in }, myRating: { _ in }))
        #expect(try await model.rate(3) == .cancelled)
        #expect(model.myRating == nil)
        #expect(await ratings.scores.isEmpty)
    }

    @Test("Oy silinir, özet yeniden okunur; yazma hatası fırlatılır ve oy değişmez")
    func removeAndFailures() async throws {
        let ratings = ScriptedRatings(summaries: [community, nil])
        let reported = Reported()
        let sources = StationDetailSources.testing(stations: ScriptedStationRepository(results: []), ratings: ratings)
        let model = StationRatingsModel(
            stationID: station.id, myRating: 4, sources: sources,
            changes: RatingChanges(summary: { _ in }, myRating: { reported.values.append($0) }))
        await model.load()
        #expect(try await model.removeRating() == .removed)
        #expect(model.myRating == nil)
        #expect(model.state == .loaded(nil))
        #expect(reported.values == [nil])
        #expect(await ratings.removals == 1)

        let failing = StationRatingsModel(
            stationID: station.id, myRating: 2,
            sources: .testing(
                stations: ScriptedStationRepository(results: []), ratings: ScriptedRatings(failsWrites: true)),
            changes: RatingChanges(summary: { _ in }, myRating: { _ in }))
        await #expect(throws: URLError.self) { try await failing.rate(4) }
        #expect(failing.myRating == 2)
        #expect(failing.isSaving == false)
    }
}

/// `RatingChanges` ile bildirilen oylar.
@MainActor
private final class Reported {
    var values: [Int?] = []
}
