/// Yolda yeniden plan (`POST /journeys/{id}/replans`): araç, hedef ve tercihler yolculuğun etkin planından alınır;
/// başlangıç güncel konum ve bataryadır. Hesap biten plan yolculuğun **bekleyen** planıdır; navigasyona uygulanınca
/// `JourneyRepository.applyPlan` ile onaylanır. Yeni bir istek önceki bekleyen hesabı iptal eder.
public protocol JourneyReplanning: Sendable {
    /// Hesabı başlatır ve bitmesini bekler.
    /// - Returns: Önerilen plan (alternatifler istenmez).
    /// - Throws: `RoutePlanError`.
    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan
}

/// Yeniden planın girdisi.
public struct JourneyReplanRequest: Sendable, Hashable {
    public let journeyID: Journey.ID
    /// Sürücünün konumu.
    public let position: GeoCoordinate
    /// Güncel batarya (araçtan alınmıyorsa planın tahmini).
    public let battery: BatteryLevel
    /// Henüz geçilmemiş kullanıcı ara noktaları (şarj durakları değil), sırayla; en çok 5.
    public let via: [Waypoint]

    /// Ara nokta: konum ve gösterilen ad.
    public struct Waypoint: Sendable, Hashable {
        public let coordinate: GeoCoordinate
        public let name: String?

        public init(coordinate: GeoCoordinate, name: String?) {
            self.coordinate = coordinate
            self.name = name
        }
    }

    public init(journeyID: Journey.ID, position: GeoCoordinate, battery: BatteryLevel, via: [Waypoint]) {
        self.journeyID = journeyID
        self.position = position
        self.battery = battery
        self.via = via
    }
}
