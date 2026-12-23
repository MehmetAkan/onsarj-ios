/// Oy özeti ve puanların dağılımı ("Oyları göster").
public struct RatingDistribution: Sendable, Hashable {
    /// Geçerli puanlar.
    public static let scores = 1...5

    public let summary: RatingSummary
    /// Her puanın (1…5) oy sayısı; oyu olmayan puan 0.
    public let counts: [Int: Int]

    /// - Parameter counts: Puan → oy sayısı. 1–5 dışındaki puan ve negatif sayı atılır; eksik puan 0 sayılır.
    public init(summary: RatingSummary, counts: [Int: Int]) {
        self.summary = summary
        self.counts = Dictionary(uniqueKeysWithValues: Self.scores.map { ($0, max(counts[$0] ?? 0, 0)) })
    }

    /// Puanın oy sayısı; 1–5 dışında 0.
    public func count(of score: Int) -> Int {
        counts[score] ?? 0
    }
}
