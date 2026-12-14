import Networking
import OnsarjCore
import OnsarjDomain

/// Rota tercihleri: durak stratejisi, kaçınmalar ve ağlar kullanıcının hesabında (`GET`/`PUT /me/route-preferences`),
/// kalıcı kaçınılan istasyonlar cihazda (`UserDefaultsRoutePreferencesStore`; alanı sözleşmede yok).
///
/// - **Son bilinen değer:** backend'den okunan ya da saklanan son hal bellekte tutulur (uygulama açık kaldıkça).
///   Okuma başarısız olursa o döner; hiç yoksa hata fırlatılır. Varsayılanlar gösterilmez: kullanıcının değişikliği
///   nesnenin tamamını gönderdiği için backend'deki kaydı ezerdi.
/// - **Yalnızca istasyonlar değiştiyse** istek atılmaz; cihazdaki kayıt güncellenir.
/// - **Tek seferlik geçiş:** backend'den önce tercihler cihazda saklanıyordu. Okumada cihazdaki kaydın backend alanları
///   varsayılan değilse: backend varsayılanları döndürdüyse kayıt yok sayılır ve cihazdaki değerler `PUT` ile taşınır;
///   backend'de varsayılandan farklı bir kayıt varsa backend kazanır. İki durumda da cihazdaki kaydın backend alanları
///   silinir, istasyonlar kalır. Backend "kayıt yok" ile "varsayılanlar saklanmış"ı ayırt ettirmez; varsayılan yanıtın
///   kayıt yok sayılması bu yüzdendir (`Docs/Backend/api-inceleme.md`). Taşıma başarısız olursa cihazdaki kayıt
///   kalır, okuma cihazdaki hali döner ve sonraki okumada yeniden denenir.
///
/// Tek örnek uygulama boyunca paylaşılır (`App/Composition`); actor olduğu için okuma ve yazma sırayla işlenir.
public actor RemoteRoutePreferencesStore: RoutePreferencesStoring {
    private let client: APIClient
    private let local: UserDefaultsRoutePreferencesStore
    private let log = Log(.routePreferences)
    /// Backend'den okunan ya da saklanan son hal; istasyonlar boş.
    private var lastKnown: RoutePreferences?

    /// - Parameters:
    ///   - client: Oturumun token'ını gönderen istemci.
    ///   - local: Kalıcı kaçınılan istasyonlar ve geçişi bekleyen eski kayıt.
    public init(client: APIClient, local: UserDefaultsRoutePreferencesStore) {
        self.client = client
        self.local = local
    }

    public func load() async throws -> RoutePreferences {
        let stored = await local.load()
        let remote: RoutePreferences
        do {
            remote = try await client.send(RoutePreferencesRequests.get()).preferences
        } catch {
            log.error("Rota tercihleri okunamadı: \(Self.summary(error))")
            guard let lastKnown else { throw Self.mapped(error) }
            return Self.merged(lastKnown, stations: stored.avoidedStationIDs)
        }
        let pending = Self.serverFields(stored)
        guard pending != .default else {
            lastKnown = remote
            return Self.merged(remote, stations: stored.avoidedStationIDs)
        }
        guard remote == .default else {
            log.info("Cihazdaki eski tercihler atıldı; backend'deki kayıt geçerli.")
            return await adopt(remote, stations: stored.avoidedStationIDs)
        }
        do {
            let migrated = try await put(pending)
            log.info("Cihazdaki tercihler backend'e taşındı.")
            return await adopt(migrated, stations: stored.avoidedStationIDs)
        } catch {
            log.error("Cihazdaki tercihler taşınamadı: \(Self.summary(error))")
            return stored
        }
    }

    public func save(_ preferences: RoutePreferences) async throws -> RoutePreferences {
        let fields = Self.serverFields(preferences)
        guard fields != lastKnown else {
            return await adopt(fields, stations: preferences.avoidedStationIDs)
        }
        do {
            return await adopt(try await put(fields), stations: preferences.avoidedStationIDs)
        } catch {
            log.error("Rota tercihleri saklanamadı: \(Self.summary(error))")
            throw Self.mapped(error)
        }
    }

    // MARK: - Yardımcılar

    private func put(_ preferences: RoutePreferences) async throws -> RoutePreferences {
        let request = try RoutePreferencesRequests.put(UserRoutePreferencesDTO(preferences))
        return try await client.send(request).preferences
    }

    /// Backend'in halini son bilinen değer yapar; cihazda yalnızca istasyonlar kalır.
    private func adopt(_ remote: RoutePreferences, stations: [Station.ID]) async -> RoutePreferences {
        lastKnown = remote
        await local.save(RoutePreferences(avoidedStationIDs: stations))
        return Self.merged(remote, stations: stations)
    }

    /// Backend'de saklanan alanlar; istasyonlar boş.
    static func serverFields(_ preferences: RoutePreferences) -> RoutePreferences {
        RoutePreferences(
            chargeStops: preferences.chargeStops, avoid: preferences.avoid,
            preferredNetworks: preferences.preferredNetworks, avoidedNetworks: preferences.avoidedNetworks)
    }

    static func merged(_ remote: RoutePreferences, stations: [Station.ID]) -> RoutePreferences {
        RoutePreferences(
            chargeStops: remote.chargeStops, avoid: remote.avoid, preferredNetworks: remote.preferredNetworks,
            avoidedNetworks: remote.avoidedNetworks, avoidedStationIDs: stations)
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
