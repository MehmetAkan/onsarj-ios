/// Yolculuk listesindeki satır (`GET /journeys`): yolculuk ve planın özeti. Özet alanları, planın saklama süresi
/// dolsa da okunur; sunucu bilmiyorsa `nil`.
public struct JourneySummary: Sendable, Hashable, Identifiable {
    public let journey: Journey
    public let originName: String?
    public let destinationName: String?
    public let distanceKm: Double?
    public let totalDurationMinutes: Int?
    public let chargeStopCount: Int?

    public var id: Journey.ID { journey.id }

    public init(
        journey: Journey,
        originName: String?,
        destinationName: String?,
        distanceKm: Double?,
        totalDurationMinutes: Int?,
        chargeStopCount: Int?
    ) {
        self.journey = journey
        self.originName = originName
        self.destinationName = destinationName
        self.distanceKm = distanceKm
        self.totalDurationMinutes = totalDurationMinutes
        self.chargeStopCount = chargeStopCount
    }
}
