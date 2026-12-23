import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Açılış yapılandırmasının kaynağı (K-14): `GET /app-config` oturumdan bağımsız (`security: []`) alınır ve bellekte
/// tutulur. Alınan her yanıt cihazda saklanır; istek başarısızsa son bilinen değer kullanılır. Yapılandırma gizli
/// bilgi içermez; bu yüzden `UserDefaults`'ta durur (sunucu verisinin cihazda tutulduğu tek istisna).
///
/// **Eşzamanlılık:** `UserDefaults` `Sendable` değildir; aktör yalnızca suite adını tutar ve her çağrıda açar
/// (`UserDefaultsBatteryLevelStore` ile aynı yaklaşım).
public actor RemoteAppConfigProvider: AppConfigProviding {
    /// Son bilinen değerin anahtarı.
    static let storageKey = "onsarj.appConfig.lastKnown"

    private let client: APIClient
    private let suiteName: String?
    private let log = Log(.configuration)
    private var config: AppConfig?
    private var didLoadLastKnown = false

    /// - Parameters:
    ///   - client: Backend istemcisi.
    ///   - suiteName: Son bilinen değerin `UserDefaults` suite'i; `nil` standart depo. Testler ve fixture kipi kendi
    ///     suite'ini verir.
    public init(client: APIClient, suiteName: String? = nil) {
        self.client = client
        self.suiteName = suiteName
    }

    public func currentConfig() -> AppConfig? {
        loadLastKnownIfNeeded()
        return config
    }

    public func refresh() async {
        loadLastKnownIfNeeded()
        do {
            let dto = try await client.send(Self.request)
            config = AppConfigMapper.config(from: dto)
            defaults()?.set(try JSONEncoder().encode(dto), forKey: Self.storageKey)
            log.info("Açılış yapılandırması alındı.")
        } catch let error as APIError {
            log.notice("Açılış yapılandırması alınamadı (\(error.logSummary)); \(fallbackDescription).")
        } catch {
            log.error("Açılış yapılandırması saklanamadı.")
        }
    }

    /// `GET /app-config`; `security: []`, oturumdan bağımsız.
    private static let request = APIRequest<AppConfigDTO>(
        method: .get, path: "/app-config", requiresAuthorization: false)

    private var fallbackDescription: String {
        config == nil ? "cihazda son bilinen değer yok" : "son bilinen değer kullanılıyor"
    }

    /// Cihazdaki son bilinen değeri bir kez belleğe alır; bellekte değer varsa dokunmaz.
    private func loadLastKnownIfNeeded() {
        guard !didLoadLastKnown else { return }
        didLoadLastKnown = true
        guard config == nil, let data = defaults()?.data(forKey: Self.storageKey) else { return }
        guard let dto = try? JSONDecoder().decode(AppConfigDTO.self, from: data) else {
            log.error("Cihazdaki açılış yapılandırması çözülemedi.")
            return
        }
        config = AppConfigMapper.config(from: dto)
    }

    private func defaults() -> UserDefaults? {
        guard let suiteName else { return .standard }
        return UserDefaults(suiteName: suiteName)
    }
}
