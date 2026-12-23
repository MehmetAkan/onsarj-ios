/// Yolda yeniden plan (`POST /journeys/{id}/replans`): araç, tercihler (kaçınılan istasyonlar dahil) ve verilmezse
/// hedef yolculuğun etkin planından alınır; başlangıç güncel konum ve bataryadır. Hedef verilirse ("Buraya") yolculuk
/// aynı kalarak yeni hedefe planlanır. Hesap biten plan yolculuğun **bekleyen** planıdır; navigasyona uygulanınca
/// `JourneyRepository.applyPlan` ile onaylanır. Yeni bir istek önceki bekleyen hesabı iptal eder.
public protocol JourneyReplanning: Sendable {
    /// Hesabı başlatır ve bitmesini bekler.
    /// - Returns: Önerilen plan (alternatifler istenmez).
    /// - Throws: `RoutePlanError`; batarya verilmediyse ve sunucu tahmin edemediyse `batteryRequired`.
    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan

    /// Sunucunun yolculuğa yazdığı bekleyen planı alır (`GET /plans/{id}`); navigasyona uygulanmaz, sürücüye
    /// önerilir. Hesap bitmemiş ya da uygulanamaz plan hata sayılır.
    /// - Throws: `RoutePlanError`.
    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan
}

/// Yeniden planın girdisi.
public struct JourneyReplanRequest: Sendable, Hashable {
    public let journeyID: Journey.ID
    /// Sürücünün konumu.
    public let position: GeoCoordinate
    /// Güncel batarya (araçtan alınmıyorsa tahmin ya da sürücünün verdiği değer); `nil` ise sunucu tahmin eder.
    public let battery: BatteryLevel?
    /// Henüz geçilmemiş kullanıcı ara noktaları (şarj durakları değil), sırayla; en çok 5.
    public let via: [Waypoint]
    /// Yeni hedef ("Buraya"); `nil` ise etkin planın hedefi korunur.
    public let destination: Waypoint?

    /// Ara nokta: konum ve gösterilen ad.
    public struct Waypoint: Sendable, Hashable {
        public let coordinate: GeoCoordinate
        public let name: String?

        public init(coordinate: GeoCoordinate, name: String?) {
            self.coordinate = coordinate
            self.name = name
        }
    }

    public init(
        journeyID: Journey.ID,
        position: GeoCoordinate,
        battery: BatteryLevel?,
        via: [Waypoint],
        destination: Waypoint? = nil
    ) {
        self.journeyID = journeyID
        self.position = position
        self.battery = battery
        self.via = via
        self.destination = destination
    }
}
