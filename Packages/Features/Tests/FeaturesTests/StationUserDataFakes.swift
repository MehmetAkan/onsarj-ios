import Foundation
import OnsarjDomain

@testable import StationDetailFeature

extension StationDetailSources {
    /// Testlerin kaynakları; verilmeyen kaynak boş sahtedir, oy için hesap her zaman var.
    static func testing(
        stations: any StationRepository,
        favorites: any FavoriteStations = RecordingFavorites(),
        ratings: any StationRating = ScriptedRatings(),
        authorizeRating: @escaping @MainActor () async -> Bool = { true },
        history: (any SearchHistoryStoring)? = nil
    ) -> StationDetailSources {
        StationDetailSources(
            stations: stations, favorites: favorites, ratings: ratings, authorizeRating: authorizeRating,
            history: history)
    }
}

/// Bellekte arama geçmişi: kayıtlar en yenisi başta, aynı hedef bir kez.
actor InMemorySearchHistory: SearchHistoryStoring {
    private(set) var stored: [SearchHistoryEntry] = []

    func entries() -> [SearchHistoryEntry] { stored }

    func record(_ entry: SearchHistoryEntry) {
        stored.removeAll { $0.target == entry.target }
        stored.insert(entry, at: 0)
    }

    func remove(_ target: SearchHistoryEntry.Target) {
        stored.removeAll { $0.target == target }
    }

    func removeAll() {
        stored.removeAll()
    }
}

/// Favori isteklerini kaydeder; `fails` ise hata fırlatır.
actor RecordingFavorites: FavoriteStations {
    private let fails: Bool
    private(set) var requests: [Bool] = []

    init(fails: Bool = false) {
        self.fails = fails
    }

    func favorites() async throws -> [StationListItem] { [] }

    func setFavorite(_ id: Station.ID, _ isFavorite: Bool) async throws {
        requests.append(isFavorite)
        if fails { throw URLError(.notConnectedToInternet) }
    }
}

/// Oy istekleri: özet sırayla `summaries`'ten döner (biterse son); oy ve silme kaydedilir.
actor ScriptedRatings: StationRating {
    private var summaries: [RatingDistribution?]
    private let failsWrites: Bool
    private(set) var scores: [Int] = []
    private(set) var removals = 0

    init(summaries: [RatingDistribution?] = [nil], failsWrites: Bool = false) {
        self.summaries = summaries
        self.failsWrites = failsWrites
    }

    func rating(of id: Station.ID) async throws -> RatingDistribution? {
        if summaries.count > 1 { return summaries.removeFirst() }
        return summaries.first.flatMap { $0 }
    }

    func rate(_ id: Station.ID, score: Int) async throws -> RatingDistribution? {
        if failsWrites { throw URLError(.notConnectedToInternet) }
        scores.append(score)
        return RatingDistribution(summary: RatingSummary(average: Double(score), count: 1), counts: [score: 1])
    }

    func removeRating(of id: Station.ID) async throws {
        if failsWrites { throw URLError(.notConnectedToInternet) }
        removals += 1
    }
}
