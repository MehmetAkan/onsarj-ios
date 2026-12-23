import OnsarjDomain

/// Oy özetini (`RatingSummaryDTO`) dağılımıyla Domain modeline eşler.
///
/// Özet detaydaki kuralla eşlenir: oyu olmayan ya da ortalaması 1–5 dışında olan özet `nil`. Dağılımda
/// "1"…"5" dışındaki anahtar ve negatif sayı atılır; eksik puan 0 sayılır. Dağılım hiç yoksa tüm puanlar 0'dır
/// (özet yine gösterilir).
enum RatingDistributionMapper {
    static func distribution(from dto: RatingSummaryDTO?) -> RatingDistribution? {
        guard let summary = StationDetailMapper.rating(from: dto) else { return nil }
        var counts: [Int: Int] = [:]
        for (key, value) in dto?.distribution ?? [:] {
            if let score = Int(key) { counts[score] = value }
        }
        return RatingDistribution(summary: summary, counts: counts)
    }
}
