import Networking
import OnsarjCore
import OnsarjDomain

/// Rota tercihleri kullanıcının hesabında (`GET`/`PUT /me/route-preferences`): durak stratejisi, kaçınmalar, ağlar ve
/// kalıcı kaçınılan istasyonlar (API-6e).
///
/// - **Nesnenin tamamı:** `PUT` her alanı, istasyonlar dahil, gönderir; eksik alan backend'deki kaydı silerdi.
/// - **Son bilinen değer:** backend'den okunan ya da saklanan son hal bellekte tutulur (uygulama açık kaldıkça).
///   Okuma başarısız olursa o döner; hiç yoksa hata fırlatılır. Varsayılanlar gösterilmez: kullanıcının değişikliği
///   nesnenin tamamını gönderdiği için backend'deki kaydı ezerdi.
/// - **Çevrimdışı kayıt yok:** bağlantı yoksa kayıt `offline` hatasıyla biter; ekran değişikliği geri alır ve
///   "Değişiklik kaydedilemedi" gösterir (proje sahibinin kararı, 2026-12-20).
/// - **Tek seferlik geçiş:** backend'den önce tercihler, sonra yalnızca istasyonlar cihazda saklanıyordu
///   (`UserDefaultsRoutePreferencesStore`). Okumada cihazda kayıt varsa backend'e taşınır ve cihazdaki kayıt silinir:
///   backend'de kayıt yoksa (`updated_at == null`) cihazdaki tercihler geçer; varsa backend'in tercihleri kalır. İki
///   durumda da istasyonlar birleşir (önce backend'dekiler, en çok `maximumStations`); kimsenin seçimi kaybolmaz
///   (proje sahibinin kararı, 2026-12-20). Taşıma başarısız olursa cihazdaki kayıt kalır, okuma birleşmiş hali döner
///   ve sonraki okumada yeniden denenir.
///
/// Tek örnek uygulama boyunca paylaşılır (`App/Composition`); actor olduğu için okuma ve yazma sırayla işlenir.
public actor RemoteRoutePreferencesStore: RoutePreferencesStoring {
    /// Sözleşmedeki üst sınır (`RoutePreferences.avoided_station_ids`, `maxItems`).
    static let maximumStations = 50

    private let client: APIClient
    private let legacy: UserDefaultsRoutePreferencesStore
    private let log = Log(.routePreferences)
    /// Backend'den okunan ya da saklanan son hal.
    private var lastKnown: RoutePreferences?

    /// - Parameters:
    ///   - client: Oturumun token'ını gönderen istemci.
    ///   - local: Geçişi bekleyen eski cihaz kaydı.
    public init(client: APIClient, local: UserDefaultsRoutePreferencesStore) {
        self.client = client
        self.legacy = local
    }

    public func load() async throws -> RoutePreferences {
        let pending = await legacy.load()
        let stored: StoredRoutePreferencesDTO
        do {
            stored = try await client.send(RoutePreferencesRequests.get())
        } catch {
            log.error("Rota tercihleri okunamadı: \(Self.summary(error))")
            guard let lastKnown else { throw Self.mapped(error) }
            return lastKnown
        }
        lastKnown = stored.preferences
        guard pending != .default else { return stored.preferences }
        let migrated = Self.migrated(pending, into: stored.preferences, remoteIsStored: stored.isStored)
        guard migrated != stored.preferences else {
            legacy.reset()
            log.info("Cihazdaki eski tercihler backend'dekiyle aynı; cihazdaki kayıt silindi.")
            return migrated
        }
        do {
            let saved = try await put(migrated)
            legacy.reset()
            log.info("Cihazdaki tercihler backend'e taşındı.")
            return saved
        } catch {
            log.error("Cihazdaki tercihler taşınamadı: \(Self.summary(error))")
            return migrated
        }
    }

    public func save(_ preferences: RoutePreferences) async throws -> RoutePreferences {
        guard preferences != lastKnown else { return preferences }
        do {
            return try await put(preferences)
        } catch {
            log.error("Rota tercihleri saklanamadı: \(Self.summary(error))")
            throw Self.mapped(error)
        }
    }

    // MARK: - Yardımcılar

    /// Saklar ve sunucunun düzelttiği hali son bilinen değer yapar.
    private func put(_ preferences: RoutePreferences) async throws -> RoutePreferences {
        let request = try RoutePreferencesRequests.put(UserRoutePreferencesDTO(preferences))
        let saved = try await client.send(request).preferences
        lastKnown = saved
        return saved
    }

    /// Cihazdaki eski kaydın backend'e geçmiş hali: kayıt yoksa cihazdaki tercihler, varsa backend'inkiler; istasyonlar
    /// birleşir, önce backend'dekiler, en çok `maximumStations`.
    static func migrated(
        _ local: RoutePreferences,
        into remote: RoutePreferences,
        remoteIsStored: Bool
    ) -> RoutePreferences {
        let base = remoteIsStored ? remote : local
        var stations: [Station.ID] = []
        for station in remote.avoidedStationIDs + local.avoidedStationIDs where !stations.contains(station) {
            stations.append(station)
        }
        return RoutePreferences(
            chargeStops: base.chargeStops, avoid: base.avoid, preferredNetworks: base.preferredNetworks,
            avoidedNetworks: base.avoidedNetworks, avoidedStationIDs: Array(stations.prefix(maximumStations)))
    }

    /// Bağlantı yok ve zaman aşımı `offline`, diğer her şey `unavailable`.
    static func mapped(_ error: any Error) -> RoutePreferencesError {
        switch error {
        case APIError.offline, APIError.timedOut: .offline
        default: .unavailable
        }
    }

    private static func summary(_ error: any Error) -> String {
        (error as? APIError)?.logSummary ?? String(describing: type(of: error))
    }
}
