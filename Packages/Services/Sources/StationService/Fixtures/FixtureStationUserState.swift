// Geçici veri (K-23, K-26): backend hazır olana kadar favoriler ve kullanıcının oyları bu bellekte durur.
#if DEBUG
import Foundation

/// Fixture istasyon backend'inin kullanıcıya göre değişen hali: favoriler ve kullanıcının oyları. Yalnızca bellekte
/// durur; uygulama yeniden açılınca boşalır.
///
/// Kullanıcının oyu, kaydın topluluk dağılımına bir oy olarak eklenir; ortalama dağılımdan bir ondalıkla yeniden
/// hesaplanır (sözleşme: "Bir ondalık").
actor FixtureStationUserState {
    /// Favori istasyon kimlikleri, en yeni eklenen başta.
    private(set) var favoriteIDs: [String] = []
    private var scores: [String: Int] = [:]

    func isFavorite(_ id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    /// Ekler ya da çıkarır; tekrarı etkisizdir.
    func setFavorite(_ id: String, _ isFavorite: Bool) {
        if isFavorite {
            if !favoriteIDs.contains(id) { favoriteIDs.insert(id, at: 0) }
        } else {
            favoriteIDs.removeAll { $0 == id }
        }
    }

    func score(for id: String) -> Int? {
        scores[id]
    }

    func setScore(_ score: Int?, for id: String) {
        scores[id] = score
    }

    /// Kaydın topluluk özetine kullanıcının oyu eklenmiş hali; hiç oy yoksa `nil`.
    func rating(for id: String, base: RatingSummaryDTO?) -> RatingSummaryDTO? {
        var distribution = base?.distribution ?? [:]
        if let score = scores[id] { distribution[String(score), default: 0] += 1 }
        let count = distribution.values.reduce(0, +)
        guard count > 0 else { return nil }
        let total = distribution.reduce(0) { sum, entry in sum + (Int(entry.key) ?? 0) * entry.value }
        let average = (Double(total) / Double(count) * 10).rounded() / 10
        return RatingSummaryDTO(average: average, count: count, distribution: distribution)
    }
}
#endif
