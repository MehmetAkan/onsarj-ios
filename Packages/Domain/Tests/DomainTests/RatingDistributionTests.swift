import Testing

@testable import OnsarjDomain

@Suite("RatingDistribution")
struct RatingDistributionTests {
    @Test("1–5 dışındaki puan ve negatif sayı atılır; eksik puan 0")
    func normalizesCounts() {
        let distribution = RatingDistribution(
            summary: RatingSummary(average: 4, count: 3), counts: [0: 5, 4: 3, 5: -2, 9: 1])
        #expect(distribution.counts == [1: 0, 2: 0, 3: 0, 4: 3, 5: 0])
        #expect(distribution.count(of: 4) == 3)
        #expect(distribution.count(of: 7) == 0)
    }
}
