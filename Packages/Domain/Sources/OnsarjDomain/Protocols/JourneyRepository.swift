/// Yolculuklar (`/journeys`): navigasyonun sunucudaki kaydı. Yalnızca hesaplı kullanıcıya açıktır (K-30).
/// Hatalar `JourneyError`.
///
/// **Çevrimdışı** (CLAUDE.md 5.5): Bitmemiş son yolculuk cihazda saklanır (`lastKnownActiveJourney`); bağlantı
/// yokken uygulama yeniden açılsa da navigasyon ona dayanarak sürer. Konum bildirimi bağlantı yokken hata vermez:
/// son konum saklanır ve bağlantı gelince gönderilir. Gönderilemeyen eylemler de sırayla saklanır.
public protocol JourneyRepository: Sendable {
    /// Plandan (önerilen ya da alternatif) yolculuk oluşturur; aynı plan için ikinci çağrı aynı yolculuğu döner.
    func create(from planID: RoutePlan.ID) async throws -> Journey

    /// Yolculuğun güncel hali (uygulama açılınca ya da bağlantı gelince eşitlemek için).
    func journey(_ id: Journey.ID) async throws -> Journey

    /// Yolculuklar, en yeni başta. `activeOnly` yalnızca bitmemişleri verir (yarım kalan navigasyonu bulmak için).
    func journeys(activeOnly: Bool) async throws -> [JourneySummary]

    /// Eylemi uygular. `expectedVersion` verilir ve yolculuk değişmişse `versionConflict`.
    func perform(_ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?) async throws -> Journey

    /// Bekleyen yeniden planın navigasyona uygulandığını bildirir; yolculuğun etkin planı değişir.
    func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) async throws -> Journey

    /// Son konumu bildirir; sıra numarasını depo verir. Bağlantı yoksa konum saklanır ve hata fırlatılmaz.
    func report(_ position: JourneyPosition, for id: Journey.ID) async throws

    /// Bağlantı yokken saklanan son konumu gönderir; gönderilecek konum yoksa bir şey yapmaz.
    func sendPendingPosition(for id: Journey.ID) async throws

    /// Cihazda saklanan, bitmemiş son yolculuk; yoksa `nil`. Ağa çıkmaz.
    func lastKnownActiveJourney() async -> Journey?

    /// Sunucuya henüz gönderilemeyen eylemlerin sırasını cihazda saklar; boş sıra kaydı siler. Uygulama kapanıp
    /// açılsa da eylemler sırayla gönderilir. Ağa çıkmaz.
    func keepPendingActions(_ actions: [JourneyAction], for id: Journey.ID) async

    /// Cihazda saklanan, gönderilmeyi bekleyen eylemler, sırayla; yoksa boş. Ağa çıkmaz.
    func pendingActions(for id: Journey.ID) async -> [JourneyAction]
}
